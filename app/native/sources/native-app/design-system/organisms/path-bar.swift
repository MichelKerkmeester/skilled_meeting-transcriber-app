// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Path Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

// MARK: - 1. METRICS
/// The lengths of the path row. The theme applies the window zoom when it reads a length.
private enum TranscriberPathBarMetrics {
    static var crumbSpacing: CGFloat { TranscriberTheme.spacing5 }
    static var crumbHorizontalInset: CGFloat { TranscriberTheme.spacing5 }
    /// The height of every control in the path and the width of its carets and its ellipsis.
    static var pathTarget: CGFloat { rem(24) }
    /// The least room for the words of the current part before the fold in front of it gives way.
    static var currentWordsMinimum: CGFloat { rem(44) }
    /// Puts the Back chevron, which stands centered in its target, on the text line of the page.
    static var leadingInset: CGFloat {
        rem(TranscriberPageGrid.listTextInset) - (pathTarget - TranscriberTheme.glyphSmall) / 2
    }
}

// MARK: - 2. PATH PARTS
/// One part of the path: the place's glyph and its name. A part that opens a place brightens its
/// name under the pointer and with the keyboard on it, over the fill its button style draws.
struct FolderBrowserCrumbLabel: View {
    let crumb: FolderBrowserCrumb
    let isCurrent: Bool
    var isLink = false
    /// Only the current part takes this, in the narrowest row: its name ends in an ellipsis
    /// instead of folding away, so the path always names the place.
    var shrinks = false
    /// The current part alone: its name asks for no more than its floor, so this form is tried
    /// before the glyph goes.
    var isAlone = false
    /// The last resort under the glyph's form: the name alone, without the side room.
    var isBare = false
    @State private var isHovered = false
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    private var isLit: Bool {
        // A part that cannot be pressed does not light under the pointer.
        guard let forced else { return isCurrent || (isLink && isHovered && isEnabled) }
        return isCurrent || (isLink && forced != .rest && forced != .disabled)
    }

    /// The first letters of a name and the dots, the least a shortened part draws, so a tight row
    /// never cuts a glyph in half.
    static func floorName(_ title: String) -> String {
        title.count > 4 ? String(title.prefix(3)) + "…" : title
    }

    var body: some View {
        HStack(spacing: TranscriberPathBarMetrics.crumbSpacing) {
            if !isBare {
                TranscriberStoredIcon(symbol: crumb.symbol, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(isLit ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            name
        }
        .padding(.horizontal, isBare ? 0 : TranscriberPathBarMetrics.crumbHorizontalInset)
        .frame(height: TranscriberPathBarMetrics.pathTarget)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }

    private var words: some View {
        Text(crumb.title)
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(isLit ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
            .lineLimit(1)
    }

    @ViewBuilder
    private var name: some View {
        if shrinks {
            // The ideal width is what the row asks for when it picks a form. The words then take
            // whatever the row has left, never less than their floor.
            PathNameFloorLayout(ideal: isAlone ? nil : TranscriberPathBarMetrics.currentWordsMinimum,
                                // A point of slack, so rounding never cuts the floor itself.
                                slack: rem(1)) {
                Text(Self.floorName(crumb.title))
                    .font(TranscriberTheme.captionMedium())
                    .lineLimit(1)
                    .fixedSize()
                    .hidden()
                    .accessibilityHidden(true)
                words.truncationMode(.tail)
            }
        } else {
            // Every part keeps its true width, so the row folds a whole part into the ellipsis
            // instead of accepting a shortened word as a fit.
            words
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(isCurrent ? 1 : 0)
        }
    }
}

/// Gives a shortened name what the row offers, and never less than its floor, the first of its two
/// parts. `ideal` is what it asks for while the row picks a form, nil for the floor alone.
private struct PathNameFloorLayout: Layout {
    let ideal: CGFloat?
    let slack: CGFloat

    private func width(_ proposed: CGFloat?, subviews: Subviews) -> CGFloat {
        let full = subviews[1].sizeThatFits(.unspecified).width
        let floor = min(subviews[0].sizeThatFits(.unspecified).width + slack, full)
        guard let proposed else { return max(ideal ?? floor, floor) }
        return max(min(proposed, full), floor)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        return CGSize(width: width(proposal.width, subviews: subviews),
                      height: subviews[1].sizeThatFits(.unspecified).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: .unspecified)
        subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading,
                          proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

/// The caret after a part. It takes the same room in every state, so pointing at the path never
/// moves it. Between two parts it reads as the separator and points down once it can be pressed.
private struct PathCaretLabel: View {
    /// True after the last part, where no separator stands and the caret points down from the start.
    let isTrailing: Bool
    @State private var isHovered = false
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    private var isLit: Bool {
        guard let forced else { return isEnabled && (isHovered || isFocused) }
        return forced != .rest && forced != .disabled
    }

    var body: some View {
        TranscriberIcon(isTrailing || isLit ? .caretDown : .caretRight, size: TranscriberTheme.glyphSmall)
            .foregroundStyle(isLit ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
            .frame(width: TranscriberPathBarMetrics.pathTarget, height: TranscriberPathBarMetrics.pathTarget)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }
}

/// The pointing hand over a part that opens a place, as over any link.
private struct PathLinkPointer: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) {
            content.pointerStyle(.link)
        } else {
            content.onContinuousHover { phase in
                switch phase {
                case .active: NSCursor.pointingHand.set()
                case .ended: NSCursor.arrow.set()
                }
            }
        }
    }
}

// MARK: - 3. ROW PLAN
/// The widths of the path and the controls beside it. The path folds its middle parts into the
/// ellipsis before the controls shrink, the model chip takes its short name before the current
/// place truncates, and the view switch and mode control keep their width.
struct TranscriberPathRowPlan: Equatable {
    var path: CGFloat
    var controls: CGFloat
    var spacing: CGFloat

    static func plan(available: CGFloat?, pathFull: CGFloat, pathMinimal: CGFloat,
                     controlsFull: CGFloat, controlsMinimum: CGFloat, spacing: CGFloat) -> Self {
        let wholePath = min(pathMinimal, pathFull)
        let fullControls = max(controlsFull, controlsMinimum)
        guard let available, available.isFinite else {
            return Self(path: pathFull, controls: fullControls, spacing: spacing)
        }
        let usable = max(available - spacing, 0)
        let pathWithFullControls = usable - fullControls
        if pathWithFullControls >= wholePath {
            return Self(path: pathWithFullControls, controls: fullControls, spacing: spacing)
        }
        let controlsWithWholePath = usable - wholePath
        if controlsWithWholePath >= controlsMinimum {
            return Self(path: wholePath, controls: controlsWithWholePath, spacing: spacing)
        }
        return Self(path: max(usable - controlsMinimum, 0), controls: controlsMinimum, spacing: spacing)
    }
}

/// Lays out the path and its controls by that plan, so a wider row never takes a part away that
/// a narrower one showed.
private struct TranscriberPathRowLayout: Layout {
    let spacing: CGFloat

    struct Sizes {
        let pathFull: CGFloat
        let controlsFull: CGFloat
        let controlsMinimum: CGFloat
    }

    struct Cache {
        var sizes: Sizes?
        /// The narrowest whole trail, measured only when the full path does not fit beside the
        /// full controls, since only a tight row reads it.
        var pathMinimal: CGFloat?
    }

    func makeCache(subviews: Subviews) -> Cache { Cache() }

    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = Cache()
    }

    private func sizes(_ subviews: Subviews) -> Sizes {
        Sizes(pathFull: subviews[0].sizeThatFits(.unspecified).width,
              controlsFull: subviews[1].sizeThatFits(.unspecified).width,
              controlsMinimum: subviews[1].sizeThatFits(ProposedViewSize(width: 0, height: nil)).width)
    }

    private func measured(_ subviews: Subviews, cache: inout Cache) -> Sizes {
        if let sizes = cache.sizes { return sizes }
        let computed = sizes(subviews)
        cache.sizes = computed
        return computed
    }

    /// The narrowest trail with the current place whole. Measured on demand: a row that fits the
    /// full path beside the full controls takes the roomy branch of the plan without it, and only
    /// a tighter row reads this width.
    private func pathMinimal(_ subviews: Subviews, cache: inout Cache) -> CGFloat {
        if let minimal = cache.pathMinimal { return minimal }
        let width = subviews[2].sizeThatFits(.unspecified).width
        cache.pathMinimal = width
        return width
    }

    /// The row plan for one proposal. The whole path never exceeds the full path, so a proposal
    /// that fits the full path beside the full controls takes the roomy branch whatever the
    /// minimal trail measures, and that measure waits until a tighter proposal needs it.
    private func rowPlan(available: CGFloat?, subviews: Subviews, cache: inout Cache) -> TranscriberPathRowPlan {
        let measured = measured(subviews, cache: &cache)
        let fullControls = max(measured.controlsFull, measured.controlsMinimum)
        guard let available, available.isFinite else {
            return TranscriberPathRowPlan(path: measured.pathFull, controls: fullControls, spacing: spacing)
        }
        let pathWithFullControls = max(available - spacing, 0) - fullControls
        if pathWithFullControls >= measured.pathFull {
            return TranscriberPathRowPlan(path: pathWithFullControls, controls: fullControls, spacing: spacing)
        }
        return TranscriberPathRowPlan.plan(
            available: available, pathFull: measured.pathFull, pathMinimal: pathMinimal(subviews, cache: &cache),
            controlsFull: measured.controlsFull, controlsMinimum: measured.controlsMinimum, spacing: spacing)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        guard subviews.count >= 3 else { return .zero }
        let plan = rowPlan(available: proposal.width, subviews: subviews, cache: &cache)
        let pathSize = subviews[0].sizeThatFits(ProposedViewSize(width: plan.path, height: proposal.height))
        let controlsSize = subviews[1].sizeThatFits(ProposedViewSize(width: plan.controls, height: proposal.height))
        let idealWidth = plan.path + spacing + plan.controls
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? idealWidth
        let height = proposal.height ?? max(pathSize.height, controlsSize.height)
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        guard subviews.count >= 3 else { return }
        let plan = rowPlan(available: bounds.width, subviews: subviews, cache: &cache)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading,
                          proposal: ProposedViewSize(width: plan.path, height: bounds.height))
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing,
                          proposal: ProposedViewSize(width: plan.controls, height: bounds.height))
        subviews[2].place(at: CGPoint(x: bounds.minX, y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: 0, height: 0))
    }
}

// MARK: - 4. PATH BAR
/// The browser's one header row: back and forward, the full path from Meetings down to the
/// selection, the quiet count and length figure, then the caller's controls such as the slider and
/// the view switch. Each part before the last one is a link to its place. The caret after a part
/// that holds folders, and a secondary click on the part, list the places inside it in the Menu
/// panel. A path too long for the row folds its middle parts into an ellipsis, as Untitled UI's
/// breadcrumbs collapse, and the ellipsis lists the parts it hides. The last part never folds: in
/// the narrowest row it alone shortens and ends in an ellipsis, never under its first letters.
struct TranscriberPathBar<Controls: View>: View {
    let crumbs: [FolderBrowserCrumb]
    let meta: String
    var history = FolderBrowserHistory()
    var visits: DashboardVisits? = nil
    /// Set by a page whose Back goes somewhere without an earlier visit, as an opened meeting's does.
    var canGoBack: Bool? = nil
    /// Holds one part or caret in a state for a picture, by the part's id or `caret-` and its id.
    var forcedState: (id: String, state: TranscriberForcedInteractionState)? = nil
    /// True while the keyboard is on the path, so the page leaves that part its keys.
    var onFocusChange: ((Bool) -> Void)? = nil
    /// Opens the place a part stands for.
    let onOpen: (MeetingsFolderLocation) -> Void
    let onBack: () -> Void
    let onForward: () -> Void
    let menuSections: (FolderBrowserCrumb) -> [TranscriberActionSection]
    @ViewBuilder let controls: () -> Controls
    @FocusState private var pathFocused: Bool

    var body: some View {
        let crumbSections = Dictionary(crumbs.filter(\.hasMenu).map { ($0.id, menuSections($0)) },
                                       uniquingKeysWith: { first, _ in first })
        HStack(spacing: TranscriberTheme.spacing4) {
            chevron("chevron.left", label: "Back", shortcut: FolderBrowserLogic.backShortcut,
                    enabled: canGoBack ?? visits.map { !$0.back.isEmpty } ?? history.canGoBack, action: onBack)
            chevron("chevron.right", label: "Forward", shortcut: FolderBrowserLogic.forwardShortcut,
                    enabled: visits.map { !$0.forward.isEmpty } ?? history.canGoForward, action: onForward)
            // The path folds its middle parts into "…" before the model chip shortens, and the
            // current place only truncates after both, so the view switch stays whole.
            TranscriberPathRowLayout(spacing: TranscriberTheme.spacing4) {
                pathArea(crumbSections: crumbSections)
                ZStack(alignment: .trailing) { controls() }
                minimalWholeTrail(crumbSections: crumbSections)
                    .hidden()
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, TranscriberPathBarMetrics.leadingInset)
        .padding(.trailing, rem(TranscriberPageGrid.listTextInset))
        .frame(height: rem(TranscriberPageGrid.pathRowHeight))
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
        }
    }

    /// The trails the bar tries in order: with the figure while it fits, then longest first. The
    /// last whole trail carries the whole current place, so lowering the proposed width folds
    /// first. Only then does the current part shorten, and after that the fold leaves it the row.
    private func pathArea(crumbSections: [String: [TranscriberActionSection]]) -> some View {
        ViewThatFits(in: .horizontal) {
            if !meta.isEmpty {
                HStack(spacing: TranscriberTheme.spacing8) {
                    trailView(crumbs.map(FolderBrowserTrailPart.crumb), crumbSections: crumbSections)
                    Spacer(minLength: 0)
                    Text(meta).font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1).fixedSize()
                        // With the row's own gap the figure stands 12 points from the controls.
                        .padding(.trailing, TranscriberTheme.spacing8)
                }
            }
            ForEach(Array(FolderBrowserLogic.trails(crumbs).enumerated()), id: \.offset) { _, trail in
                trailView(trail, crumbSections: crumbSections)
            }
            if let shortest = FolderBrowserLogic.trails(crumbs).last, shortest.count > 1 {
                trailView(shortest, crumbSections: crumbSections, shrinksCurrent: true)
            }
            if let current = crumbs.last {
                trailView([.crumb(current)], crumbSections: crumbSections, shrinksCurrent: true,
                          currentIsAlone: true)
                // Where even the glyph has no room, the name stands alone. Its places stay in the
                // secondary click menu.
                crumbView(current, isLast: true,
                          sections: current.hasMenu ? (crumbSections[current.id] ?? []) : [],
                          shrinks: true, isBare: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .focused($pathFocused)
        .onChange(of: pathFocused) { _, focused in onFocusChange?(focused) }
        .onDisappear { onFocusChange?(false) }
    }

    /// The narrowest trail with the current place whole, measured out of sight. Its width tells
    /// the row how much it must keep before the model chip or the current place gives way. It
    /// draws only the labels and their slots, so it registers no second menu or context menu.
    private func minimalWholeTrail(crumbSections: [String: [TranscriberActionSection]]) -> some View {
        let trail = FolderBrowserLogic.trails(crumbs).last ?? []
        return HStack(spacing: 0) {
            ForEach(Array(trail.enumerated()), id: \.element.id) { index, part in
                let isLast = index == trail.count - 1
                switch part {
                case .crumb(let crumb):
                    FolderBrowserCrumbLabel(crumb: crumb, isCurrent: isLast)
                    let sections = crumb.hasMenu ? (crumbSections[crumb.id] ?? []) : []
                    if !sections.isEmpty {
                        PathCaretLabel(isTrailing: isLast)
                    } else if !isLast {
                        separator
                    }
                case .collapsed:
                    Text("…")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(width: TranscriberPathBarMetrics.pathTarget, height: TranscriberPathBarMetrics.pathTarget)
                    separator
                }
            }
        }
    }

    private func trailView(_ trail: [FolderBrowserTrailPart],
                           crumbSections: [String: [TranscriberActionSection]],
                           shrinksCurrent: Bool = false, currentIsAlone: Bool = false) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(trail.enumerated()), id: \.element.id) { index, part in
                let isLast = index == trail.count - 1
                switch part {
                case .crumb(let crumb):
                    let sections = crumb.hasMenu ? (crumbSections[crumb.id] ?? []) : []
                    crumbView(crumb, isLast: isLast, sections: sections, shrinks: isLast && shrinksCurrent,
                              isAlone: isLast && currentIsAlone)
                    if !sections.isEmpty {
                        caret(crumb, isTrailing: isLast, sections: sections)
                    } else if !isLast {
                        separator
                    }
                case .collapsed(let hidden):
                    fold(hidden)
                    separator
                }
            }
        }
    }

    private var separator: some View {
        TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
            .foregroundStyle(TranscriberTheme.textTertiary)
            .frame(width: TranscriberPathBarMetrics.pathTarget, height: TranscriberPathBarMetrics.pathTarget)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func crumbView(_ crumb: FolderBrowserCrumb, isLast: Bool, sections: [TranscriberActionSection],
                           shrinks: Bool, isAlone: Bool = false, isBare: Bool = false) -> some View {
        if let place = crumb.destination(isLast: isLast) {
            Button { onOpen(place) } label: {
                FolderBrowserCrumbLabel(crumb: crumb, isCurrent: isLast, isLink: true, shrinks: shrinks,
                                        isAlone: isAlone, isBare: isBare)
            }
            .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerSmall), compresses: false))
            // A focused button takes Space alone, and a link opens on Return as well.
            .onKeyPress(.return) { onOpen(place); return .handled }
            .modifier(PathLinkPointer())
            .help("Open \(crumb.title)")
            .accessibilityLabel("Open \(crumb.title)")
            .accessibilityRemoveTraits(.isButton)
            .accessibilityAddTraits(.isLink)
            .transcriberItemContextMenu(itemID: "path-part-\(crumb.id)", title: crumb.title, sections: sections,
                                        keepsSectionTitles: true)
            .modifier(ForcedPathState(id: crumb.id, forced: forcedState))
        } else {
            FolderBrowserCrumbLabel(crumb: crumb, isCurrent: isLast, shrinks: shrinks,
                                    isAlone: isAlone, isBare: isBare)
                .help(crumb.title)
                .transcriberItemContextMenu(itemID: "path-part-\(crumb.id)", title: crumb.title, sections: sections,
                                            keepsSectionTitles: true)
        }
    }

    private func caret(_ crumb: FolderBrowserCrumb, isTrailing: Bool, sections: [TranscriberActionSection]) -> some View {
        TranscriberMenuTrigger(
            itemID: "folder-path-\(crumb.id)",
            title: "Places in \(crumb.title)",
            sections: sections,
            keepsSectionTitles: true,
            width: 280,
            help: "Show the places in \(crumb.title)",
            kind: .quiet,
            label: { PathCaretLabel(isTrailing: isTrailing) }
        )
        .modifier(ForcedPathState(id: "caret-\(crumb.id)", forced: forcedState))
    }

    /// The parts the row has no room for, listed in the Menu panel from their ellipsis.
    private func fold(_ hidden: [FolderBrowserCrumb]) -> some View {
        let actions = hidden.compactMap { crumb in
            crumb.place.map { place in
                TranscriberAction(id: "path-hidden-\(crumb.id)", title: crumb.title, symbol: crumb.symbol) { onOpen(place) }
            }
        }
        return TranscriberMenuTrigger(
            itemID: "folder-path-hidden",
            title: "Hidden path parts: \(hidden.map(\.title).joined(separator: ", "))",
            sections: [TranscriberActionSection(id: "path-hidden", title: "Hidden path parts", actions: actions)],
            keepsSectionTitles: true,
            width: 280,
            help: "Show the hidden path parts",
            kind: .quiet,
            label: {
                Text("…")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: TranscriberPathBarMetrics.pathTarget, height: TranscriberPathBarMetrics.pathTarget)
                    .contentShape(Rectangle())
            }
        )
        .modifier(ForcedPathState(id: "hidden", forced: forcedState))
    }

    private func chevron(_ name: String, label: String, shortcut: TranscriberShortcut, enabled: Bool,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberStoredIcon(symbol: name, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(enabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                .frame(width: TranscriberPathBarMetrics.pathTarget, height: TranscriberPathBarMetrics.pathTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, disabledPlate: false))
        .disabled(!enabled)
        .help("\(label) (\(shortcut.label))")
        .accessibilityLabel(label)
        .accessibilityHint(shortcut.label)
    }
}

/// Holds one control of the path in a state for a picture and leaves the rest alone.
private struct ForcedPathState: ViewModifier {
    let id: String
    let forced: (id: String, state: TranscriberForcedInteractionState)?

    func body(content: Content) -> some View {
        content.transformEnvironment(\.transcriberForcedInteractionState) { state in
            if let forced, forced.id == id { state = forced.state }
        }
    }
}
