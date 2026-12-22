// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Action Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. ACTIONS
/// The state mark a Menu panel row draws in its mark column, in front of the icon slot.
enum TranscriberActionMark: String, Equatable, Hashable, Sendable {
    case none, on, off, mixed

    var isMarked: Bool { self == .on || self == .mixed }
}

/// What choosing a row in a section does. A plain section runs its rows. A radio section keeps
/// one row on. A checkbox section toggles each row independently and may stay open while a set
/// of filters is flipped in a run.
enum TranscriberActionGroupKind: String, CaseIterable, Equatable, Hashable, Sendable {
    case plain, radio, checkbox
}

/// One command of a list item or screen, as the action panel lists it.
struct TranscriberAction: Identifiable {
    enum Role { case normal, destructive }

    let id: String
    let title: String
    /// The row's icon. Empty leaves the icon slot out, for a list of plain values.
    var symbol: String
    var shortcut: TranscriberShortcut? = nil
    var role: Role = .normal
    var isEnabled = true
    /// Drawn but never matched by the panel: a menu item runs the same command with this key.
    var shortcutIsMenuOwned = false
    /// A second page the action opens instead of running, such as the folder list of a move.
    var children: [TranscriberActionSection]? = nil
    /// Whether this row is the current pick of a single-choice group, such as View or Sort
    /// order. VoiceOver hears it as the row's value; the checkmark symbol is only the picture.
    var isChosen = false
    /// Neutral tags after the title that say what the row's item can do, such as a model's
    /// capabilities. Each carries a glyph, so none rests on colour.
    var badges: [TranscriberActionBadge] = []
    /// Aliases are searchable without crowding the visible title.
    var searchTerms = ""
    /// A second command the highlighted row runs on Command-Return, such as making a model the
    /// default instead of choosing it once.
    var alternate: TranscriberActionAlternate? = nil
    /// A page the Right arrow opens for this row without running it, such as a model's
    /// settings. Left or Escape comes back.
    var detail: TranscriberActionDetail? = nil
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
    var mark: TranscriberActionMark = .none
    /// The current value shown on the right of a row that opens a choice page, before its chevron.
    var valueText: String? = nil
    /// Words to mark in the row title and subtitle with the shared search highlight.
    var highlightTerms: [String] = []
    /// Whether the row marks the panel's typed filter query, as searchable skill rows do.
    var highlightsQuery = false
    var perform: () -> Void = {}
}

/// One neutral tag on an action row.
struct TranscriberActionBadge: Equatable, Hashable {
    let text: String
    var symbol: String? = nil
}

/// The Command-Return command of an action row.
struct TranscriberActionAlternate {
    let title: String
    let perform: () -> Void
}

/// The Right-arrow page of an action row.
struct TranscriberActionDetail {
    let title: String
    let sections: [TranscriberActionSection]
}

/// A short dismissible note above a panel's list that explains what the list holds, shown until
/// the person closes it, as a first-run tip does.
struct TranscriberActionPanelNotice {
    let title: String
    let message: String
    let onDismiss: () -> Void
}

extension View {
    /// Names the current pick of a single-choice menu or panel row to VoiceOver. A row that is
    /// not chosen keeps no value at all, rather than an empty one.
    @ViewBuilder
    func transcriberChosenValue(_ isChosen: Bool) -> some View {
        if isChosen {
            accessibilityValue(Text("Current"))
        } else {
            self
        }
    }
}

struct TranscriberActionSection: Identifiable {
    let id: String
    var title: String? = nil
    var actions: [TranscriberAction]
    /// A quieter word after the group title that says what the group is, such as "Built in".
    var note: String? = nil
    /// How choosing a row in this section behaves, as radio or checkbox group.
    var kind: TranscriberActionGroupKind = .plain
    /// Whether a checkbox section stays open while the person flips several of its rows.
    var staysOpen: Bool = false
}

enum TranscriberActionPanelLogic {
    /// Centers the selected row in the panel's scroll view, so keyboard movement always brings
    /// a whole row into view and never leaves the next command as a sliver at the edge.
    static let selectedRowScrollAnchor: UnitPoint = .center
    /// The list viewport height in unzoomed points. Without a cap it keeps the shared 340 point
    /// scroll cap, less any footer reserve. A host that bounds the whole panel passes its height so
    /// the filter field, back row, preview and footer stay visible while only the list scrolls.
    static func listHeight(maximumHeight: CGFloat?, showsFilterField: Bool, hasBackRow: Bool,
                           hasPreview: Bool, footerReserved: CGFloat) -> CGFloat {
        let sharedCap = TranscriberListMetrics.actionPanelScrollCap - footerReserved
        guard let maximumHeight else { return sharedCap }
        var chrome = footerReserved
        if showsFilterField { chrome += TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline }
        if hasBackRow { chrome += TranscriberListMetrics.actionPanelBackRowHeight }
        if hasPreview { chrome += TranscriberListMetrics.actionPanelPreviewHeight }
        return max(TranscriberListMetrics.minimumActionPanelListHeight, maximumHeight - chrome)
    }

    /// The sections whose actions match every word of the query, in their own order. An empty
    /// query keeps everything; a section left with no match is dropped.
    /// A row matches on its title and its description line, so a search can find a row by
    /// what it does. A search-only row is left out of an empty query.
    static func filtered(_ sections: [TranscriberActionSection], query: String) -> [TranscriberActionSection] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else {
            return sections.compactMap { section in
                guard section.actions.contains(where: \.isSearchOnly) else { return section }
                let listed = section.actions.filter { !$0.isSearchOnly }
                guard !listed.isEmpty else { return nil }
                return TranscriberActionSection(id: section.id, title: section.title, actions: listed, note: section.note,
                                           kind: section.kind, staysOpen: section.staysOpen)
            }
        }
        return sections.compactMap { section in
            let matching = section.actions.filter { action in
                let text = [action.title, action.subtitle ?? "", action.searchTerms].joined(separator: " ")
                return words.allSatisfy { text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            }
            guard !matching.isEmpty else { return nil }
            return TranscriberActionSection(id: section.id, title: section.title, actions: matching, note: section.note,
                                       kind: section.kind, staysOpen: section.staysOpen)
        }
    }

    static func flattened(_ sections: [TranscriberActionSection]) -> [TranscriberAction] {
        sections.flatMap(\.actions)
    }

    /// The enabled action that answers a shortcut. A shortcut a menu item owns is left to the menu.
    static func action(for shortcut: TranscriberShortcut, in sections: [TranscriberActionSection]) -> TranscriberAction? {
        flattened(sections).first { $0.shortcut == shortcut && $0.isEnabled && !$0.shortcutIsMenuOwned }
    }

    /// The first action that can run, which the panel selects when it opens or its filter changes.
    static func firstEnabledID(in sections: [TranscriberActionSection]) -> String? {
        flattened(sections).first(where: \.isEnabled)?.id
    }

    /// The row a choice menu marks as current, so a menu opened on a checked value starts its
    /// keyboard focus there and accepting with Return keeps the current choice.
    static func checkedID(in sections: [TranscriberActionSection]) -> String? {
        flattened(sections).first { mark(of: $0) == .on }?.id
    }

    /// The effective mark of a row: the explicit mark, or a chosen flag on panels written
    /// before the mark column existed.
    static func mark(of action: TranscriberAction) -> TranscriberActionMark {
        action.mark == .none && action.isChosen ? .on : action.mark
    }

    /// Whether a panel draws its mark column: as soon as one row in it can carry a mark.
    static func showsMarkColumn(_ sections: [TranscriberActionSection]) -> Bool {
        flattened(sections).contains { mark(of: $0) != .none }
    }

    /// The next enabled action up or down from the current one, staying put at either end.
    static func moved(_ current: String?, in sections: [TranscriberActionSection], by offset: Int) -> String? {
        let enabled = flattened(sections).filter(\.isEnabled).map(\.id)
        return TranscriberListSelection.moved(current, in: enabled, by: offset)
    }

    /// The next enabled action up or down, wrapping at both ends as a native menu does.
    static func movedWrapping(_ current: String?, in sections: [TranscriberActionSection], by offset: Int) -> String? {
        let enabled = flattened(sections).filter(\.isEnabled).map(\.id)
        guard !enabled.isEmpty else { return nil }
        guard let current, let index = enabled.firstIndex(of: current) else {
            return offset >= 0 ? enabled.first : enabled.last
        }
        let count = enabled.count
        return enabled[((index + offset) % count + count) % count]
    }

    /// The last enabled action, which End and Option-Down jump to.
    static func lastEnabledID(in sections: [TranscriberActionSection]) -> String? {
        flattened(sections).last(where: \.isEnabled)?.id
    }

    /// The action a visible page of rows away, clamped to the ends. A page is the rows that fit
    /// in the panel's scroll cap at the row height.
    static func pageMoved(_ current: String?, in sections: [TranscriberActionSection], by pages: Int,
                          pageRows: Int = Int(TranscriberListMetrics.actionPanelScrollCap / TranscriberListMetrics.actionPanelRowHeight)) -> String? {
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
    static func typeSelectMatch(prefix: String, in sections: [TranscriberActionSection], from current: String?) -> String? {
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
struct TranscriberTypeToSelect: Equatable {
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
struct TranscriberActionPanelState {
    struct Page {
        let title: String
        var sections: [TranscriberActionSection]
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

    /// Flips the panel open or closed, as the action bar button and shortcut do.
    mutating func toggle() {
        if isOpen { close() } else { open() }
    }

    func currentSections(root: [TranscriberActionSection]) -> [TranscriberActionSection] {
        pages.last?.sections ?? root
    }

    func visibleSections(root: [TranscriberActionSection]) -> [TranscriberActionSection] {
        TranscriberActionPanelLogic.filtered(currentSections(root: root), query: query)
    }

    /// The highlighted action: the stored one while it is shown and enabled, else the first that can run.
    func selectedID(root: [TranscriberActionSection]) -> String? {
        let sections = visibleSections(root: root)
        if let selection, TranscriberActionPanelLogic.flattened(sections).contains(where: { $0.id == selection && $0.isEnabled }) {
            return selection
        }
        return TranscriberActionPanelLogic.firstEnabledID(in: sections)
    }

    mutating func move(by offset: Int, root: [TranscriberActionSection]) {
        selection = TranscriberActionPanelLogic.movedWrapping(selectedID(root: root), in: visibleSections(root: root), by: offset)
    }

    mutating func moveToFirst(root: [TranscriberActionSection]) {
        selection = TranscriberActionPanelLogic.firstEnabledID(in: visibleSections(root: root))
    }

    mutating func moveToLast(root: [TranscriberActionSection]) {
        selection = TranscriberActionPanelLogic.lastEnabledID(in: visibleSections(root: root))
    }

    mutating func movePage(by pages: Int, root: [TranscriberActionSection]) {
        selection = TranscriberActionPanelLogic.pageMoved(selectedID(root: root), in: visibleSections(root: root), by: pages)
    }

    /// Chooses a row inside its section. A row that opens a page keeps the panel open, a
    /// checkbox row in a staying-open section flips and keeps the panel open, and any other
    /// leaf row closes the panel and comes back for the screen to perform.
    mutating func choose(_ action: TranscriberAction, in section: TranscriberActionSection?) -> TranscriberAction? {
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
    mutating func run(_ action: TranscriberAction) -> TranscriberAction? {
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
    mutating func openPage(title: String, sections: [TranscriberActionSection]) {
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

extension TranscriberActionPanelState {
    /// The Command-K overlay of a screen whose panel owns one root list. The state resolves the
    /// open page, filter and selection from the root sections, and a chosen row runs through
    /// `run` so a chooser page stays open and a leaf closes the panel before performing.
    @MainActor
    static func overlay(root: [TranscriberActionSection],
                        panel: Binding<TranscriberActionPanelState>) -> TranscriberActionPanelOverlay {
        TranscriberActionPanelOverlay(
            pageTitle: panel.wrappedValue.pageTitle,
            sections: panel.wrappedValue.visibleSections(root: root),
            selectedID: panel.wrappedValue.selectedID(root: root),
            query: panel.query,
            onQueryChanged: { panel.wrappedValue.selection = nil },
            onRun: { action in
                var current = panel.wrappedValue
                let resolved = current.run(action)
                panel.wrappedValue = current
                resolved?.perform()
            },
            onDismiss: { panel.wrappedValue.close() }
        )
    }
}

// MARK: - 7. ACTION PANEL
extension TranscriberListMetrics {
    /// The floating shadow the action panel casts, the documented 25 point radius and 18 point
    /// vertical offset shared by the Menu panel family.
    static let actionPanelShadowRadius: CGFloat = 25
    static let actionPanelShadowOffsetY: CGFloat = 18
}

/// The list of every action for the selected item: sections, icons and shortcuts, filtered by
/// typing in its own field. The owner routes the arrow keys, return and escape to it.
struct TranscriberActionPanel: View {
    var pageTitle: String? = nil
    let sections: [TranscriberActionSection]
    let selectedID: String?
    @Binding var query: String
    /// The field's prompt on the first page, such as "Search models…".
    var placeholder: String = "Search actions…"
    /// One line under the list that names the panel's keys, as a command menu's footer does.
    var footer: String? = nil
    /// A fixed footer of clickable actions, such as the slash list's New, Import and Manage controls.
    var footerActions: AnyView? = nil
    /// Whether the highlighted row carries the Return key hint. Lists whose header or footer already
    /// names Return turn it off so the row keeps its own source value and chevron.
    var showsRowReturnHint: Bool = true
    /// The panel's width in unzoomed points.
    var width: CGFloat = TranscriberListMetrics.actionPanelWidth
    /// A first-run tip above the list.
    var notice: TranscriberActionPanelNotice? = nil
    var header: AnyView? = nil
    /// The field's VoiceOver name, such as "Search skills".
    var queryLabel: String = "Search for actions"
    /// What the empty list says, naming what was searched, such as "No matching skills".
    var emptyMessage: String = TranscriberActionPanelEmpty.defaultMessage
    /// False for the List variant, which has no filter field, and for a context panel before
    /// the first typed character reveals it.
    var showsFilterField: Bool = true
    /// Where the back row goes when a page is open.
    var onBack: (() -> Void)? = nil
    /// Drawn by the floating host, which supplies the AppKit menu roles itself.
    var drawsSurface: Bool = true
    /// A two-column page, such as the slash inserter, whose sections are split either side of a
    /// central hairline. Nil draws the standard single-column list.
    var columnSections: [[TranscriberActionSection]]? = nil
    /// The most height the whole panel may take in unzoomed points, or nil for the shared list cap.
    /// A bounded panel keeps its filter field and footer and scrolls only its command list.
    var maximumHeight: CGFloat? = nil
    /// Called when the pointer enters a row, so the pointer and the keyboard share one highlight.
    var onHover: ((String) -> Void)? = nil
    let onRun: (TranscriberAction) -> Void
    @FocusState private var queryFocused: Bool
    @State private var noticeDismissed = false

    /// The highlighted row's preview, shown while any listed row carries one.
    private var preview: (title: String, text: String)? {
        let rows = TranscriberActionPanelLogic.flattened(sections)
        guard rows.contains(where: { $0.preview != nil }),
              let selected = rows.first(where: { $0.id == selectedID }), let text = selected.preview else { return nil }
        return (selected.title, text)
    }

    // Reserve the footer inside the same height the anchored presenter uses for placement.
    private var listHeight: CGFloat {
        let hasFooter = footer != nil || footerActions != nil
        let reserved = hasFooter ? TranscriberListMetrics.actionPanelFooterHeight + TranscriberListMetrics.actionPanelHairline : 0
        return rem(TranscriberActionPanelLogic.listHeight(
            maximumHeight: maximumHeight, showsFilterField: showsFilterField,
            hasBackRow: pageTitle != nil, hasPreview: preview != nil, footerReserved: reserved))
    }

    private func keyHint(_ footer: String) -> String {
        if sections.isEmpty { return "Clear the search to see all choices" }
        if pageTitle != nil { return query.isEmpty ? "← Back   ↵ Choose" : "↵ Choose" }
        guard !query.isEmpty else { return footer }
        let selected = TranscriberActionPanelLogic.flattened(sections).first { $0.id == selectedID }
        return selected?.alternate.map { "↵ Choose   ⌘↵ " + $0.title } ?? "↵ Choose"
    }

    private var showsMarkColumn: Bool {
        TranscriberActionPanelLogic.showsMarkColumn(sections)
    }

    var body: some View {
        VStack(spacing: 0) {
            if let pageTitle {
                TranscriberActionPanelBackRow(title: pageTitle) { onBack?() }
            }
            if showsFilterField {
                TextField("", text: $query)
                    .textFieldStyle(.plain)
                    .focused($queryFocused)
                    .transcriberField(pageTitle.map { "\($0)…" } ?? placeholder, value: query,
                                 isFocused: queryFocused, font: TranscriberTheme.callout(),
                                 accessibilityLabel: pageTitle ?? queryLabel, chrome: .bare)
                    .padding(.horizontal, TranscriberTheme.spacing10)
                    .frame(height: rem(TranscriberListMetrics.actionPanelSearchHeight))
                    .accessibilityIdentifier("actionPanel.query")
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
            }
            if pageTitle == nil { header }
            if let notice, !noticeDismissed, pageTitle == nil {
                TranscriberActionPanelNoticeView(notice: notice) {
                    noticeDismissed = true
                    notice.onDismiss()
                    queryFocused = true
                }
            }
            ScrollViewReader { proxy in
                ScrollView {
                    if let columnSections {
                        HStack(alignment: .top, spacing: 0) {
                            ForEach(Array(columnSections.enumerated()), id: \.offset) { index, column in
                                if index > 0 {
                                    Rectangle()
                                        .fill(TranscriberTheme.listHairline)
                                        .frame(width: TranscriberListMetrics.actionPanelHairline)
                                        .frame(maxHeight: .infinity)
                                        .accessibilityHidden(true)
                                }
                                VStack(alignment: .leading, spacing: 0) {
                                    let filtered = TranscriberActionPanelLogic.filtered(column, query: query)
                                    if filtered.isEmpty && index == 0 {
                                        TranscriberActionPanelEmpty(message: emptyMessage)
                                    }
                                    ForEach(Array(filtered.enumerated()), id: \.element.id) { sectionIndex, section in
                                        if sectionIndex > 0 {
                                            Rectangle().fill(TranscriberTheme.listHairline)
                                                .frame(height: TranscriberListMetrics.actionPanelHairline)
                                                .padding(.vertical, rem(TranscriberListMetrics.actionPanelPadding))
                                                .accessibilityHidden(true)
                                        }
                                        if let title = section.title, !title.isEmpty {
                                            TranscriberActionSectionHeader(title: title, note: section.note)
                                        }
                                        ForEach(section.actions) { action in
                                            TranscriberActionRow(action: action, isSelected: action.id == selectedID,
                                                            showsMarkColumn: showsMarkColumn,
                                                            highlightQuery: query,
                                                            showsReturnHint: showsRowReturnHint,
                                                            onHover: onHover.map { hover in { hover(action.id) } }) { onRun(action) }
                                                .id(action.id)
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(rem(TranscriberListMetrics.actionPanelPadding))
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            if sections.isEmpty {
                                TranscriberActionPanelEmpty(message: emptyMessage)
                            }
                            ForEach(Array(sections.enumerated()), id: \.element.id) { index, section in
                                if index > 0 {
                                    Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
                                        .padding(.vertical, rem(TranscriberListMetrics.actionPanelPadding))
                                        .accessibilityHidden(true)
                                }
                                if let title = section.title, !title.isEmpty {
                                    TranscriberActionSectionHeader(title: title, note: section.note)
                                }
                                ForEach(section.actions) { action in
                                    TranscriberActionRow(action: action, isSelected: action.id == selectedID,
                                                    showsMarkColumn: showsMarkColumn,
                                                    highlightQuery: query,
                                                    showsReturnHint: showsRowReturnHint,
                                                    onHover: onHover.map { hover in { hover(action.id) } }) { onRun(action) }
                                        .id(action.id)
                                }
                            }
                        }
                        .padding(rem(TranscriberListMetrics.actionPanelPadding))
                    }
                }
                .frame(maxHeight: listHeight)
                .fixedSize(horizontal: false, vertical: true)
                .onChange(of: selectedID) { _, id in
                    guard let id else { return }
                    proxy.scrollTo(id, anchor: TranscriberActionPanelLogic.selectedRowScrollAnchor)
                }
            }
            if let preview {
                TranscriberActionPanelPreview(title: preview.title, text: preview.text)
            }
            if let footerActions {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
                footerActions
                    .frame(maxWidth: .infinity, minHeight: rem(TranscriberListMetrics.actionPanelFooterHeight), alignment: .leading)
            } else if let footer {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
                Text(keyHint(footer))
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.horizontal, TranscriberTheme.spacing10)
                    .frame(maxWidth: .infinity, minHeight: rem(TranscriberListMetrics.actionPanelFooterHeight), alignment: .leading)
            }
        }
        .frame(width: rem(width))
        .background(drawsSurface ? AnyShapeStyle(TranscriberTheme.backgroundRaised) : AnyShapeStyle(Color.clear),
                    in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
        .overlay {
            if drawsSurface {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                    .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .top) {
            if drawsSurface {
                // The inset highlight runs just inside the Slate edge, as on the mockup's panel.
                Rectangle()
                    .fill(TranscriberTheme.textPrimary.opacity(TranscriberListMetrics.topHighlightOpacity))
                    .frame(height: 1)
                    .padding(.top, TranscriberTheme.hairline)
                    .padding(.horizontal, TranscriberTheme.spacing12)
                    .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
        .shadow(color: drawsSurface ? TranscriberTheme.shadow.opacity(TranscriberTheme.opacityHeavy) : .clear,
                radius: rem(TranscriberListMetrics.actionPanelShadowRadius),
                y: rem(TranscriberListMetrics.actionPanelShadowOffsetY))
        .onAppear { queryFocused = showsFilterField }
        .onChange(of: showsFilterField) { _, show in
            if show { queryFocused = true }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(pageTitle.map { "Back to \($0)" } ?? "Actions")
    }
}

/// The top row of a page inside the Menu panel: a back chevron and the page title.
struct TranscriberActionPanelBackRow: View {
    let title: String
    let onBack: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: onBack) {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon(.caretLeft, size: rem(10))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, TranscriberTheme.spacing10)
            .frame(maxWidth: .infinity, minHeight: rem(28), alignment: .leading)
            .background(isHovering ? TranscriberTheme.backgroundHover : Color.clear)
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
struct TranscriberActionRow: View {
    let action: TranscriberAction
    let isSelected: Bool
    var showsMarkColumn: Bool = false
    var highlightQuery: String = ""
    var showsReturnHint = true
    var onHover: (() -> Void)? = nil
    let onRun: () -> Void

    private var effectiveMark: TranscriberActionMark {
        TranscriberActionPanelLogic.mark(of: action)
    }

    private var highlightTerms: [String] {
        if !action.highlightTerms.isEmpty { return action.highlightTerms }
        return action.highlightsQuery ? TranscriberSearchHighlightLogic.terms(in: highlightQuery) : []
    }

    private func styledText(_ text: String, font: Font) -> Text {
        let terms = highlightTerms
        guard !terms.isEmpty else { return Text(text) }
        return Text(TranscriberSearchHighlightLogic.attributed(text, terms: terms, font: font))
    }

    var body: some View {
        let ink: Color = !action.isEnabled
            ? TranscriberTheme.textTertiary
            : (action.role == .destructive ? TranscriberTheme.destructiveText : TranscriberTheme.textPrimary)
        let iconInk: Color = !action.isEnabled
            ? TranscriberTheme.textTertiary
            : (action.role == .destructive ? TranscriberTheme.destructiveText : TranscriberTheme.textSecondary)
        return Button(action: onRun) {
            HStack(alignment: action.subtitle == nil ? .center : .top, spacing: TranscriberTheme.spacing10) {
                if showsMarkColumn {
                    markView
                        .frame(width: rem(14))
                        .padding(.trailing, -TranscriberTheme.spacing4)
                        .padding(.top, action.subtitle == nil ? 0 : rem(6))
                }
                // The mark column carries the choice, so a chosen row keeps its own icon.
                if !action.symbol.isEmpty {
                    TranscriberStoredIcon(symbol: action.symbol, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(iconInk)
                        .frame(width: rem(15))
                        .padding(.top, action.subtitle == nil ? 0 : rem(2))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    HStack(spacing: TranscriberTheme.spacing10) {
                        styledText(action.title, font: TranscriberTheme.calloutMedium())
                            .foregroundStyle(ink)
                            .lineLimit(1)
                            .layoutPriority(2)
                        if action.subtitle != nil {
                            ForEach(action.badges, id: \.self) { badge in
                                TranscriberBadge(text: badge.text, tone: .neutral, symbol: badge.symbol, neutralInk: TranscriberTheme.textSecondary)
                                    .fixedSize()
                            }
                            Spacer(minLength: rem(8))
                            valueLabel
                            accessory
                        }
                    }
                    if let subtitle = action.subtitle {
                        styledText(subtitle, font: TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .lineLimit(isSelected ? 2 : 1)
                            .truncationMode(.tail)
                    }
                }
                if action.subtitle == nil {
                    Spacer(minLength: rem(8))
                    ForEach(action.badges, id: \.self) { badge in
                        TranscriberBadge(text: badge.text, tone: .neutral, symbol: badge.symbol, neutralInk: TranscriberTheme.textSecondary)
                            .fixedSize()
                    }
                    valueLabel
                    accessory
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing10)
            .padding(.vertical, action.subtitle == nil ? 0 : rem(6))
            .frame(maxWidth: .infinity,
                   minHeight: rem(action.subtitle == nil ? TranscriberListMetrics.actionPanelRowHeight : TranscriberListMetrics.actionPanelTwoLineRowHeight),
                   alignment: .leading)
            .background(TranscriberSelectionPlate(isSelected: isSelected, radius: TranscriberTheme.cornerSelection))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!action.isEnabled)
        .onHover { hovering in
            if hovering { onHover?() }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .transcriberChosenValue(effectiveMark == .on)
        .accessibilityHint(action.badges.map(\.text).joined(separator: ", "))
        .chatAccessibilityIdentifier(action.identifier)
    }

    /// The trailing key, return key or chevron. A described row keeps it on the title line, so
    /// the description keeps the row's full width and moving the highlight never cuts it shorter.
    @ViewBuilder
    private var accessory: some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            // Return runs the highlighted row, so it shows the return key, as Raycast does.
            if isSelected, showsReturnHint {
                TranscriberShortcutHint(shortcut: .returnKey)
            } else if !isSelected, let shortcut = action.shortcut {
                TranscriberShortcutHint(shortcut: shortcut)
            }
            // A row with a settings page keeps its disclosure chevron even while focused.
            if action.children != nil || action.detail != nil {
                TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
    }

    /// The row's current value, such as the chosen model, quieter than the title.
    @ViewBuilder
    private var valueLabel: some View {
        if let valueText = action.valueText, !valueText.isEmpty {
            Text(valueText)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textTertiary)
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
            TranscriberIcon(.check, size: rem(10))
                .foregroundStyle(TranscriberTheme.accentText)
                .accessibilityHidden(true)
        case .mixed:
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMicro)
                .fill(TranscriberTheme.accentText)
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
struct TranscriberActionPanelEmpty: View {
    static let defaultMessage = "No matching actions"
    var message: String = defaultMessage

    var body: some View {
        Text(message)
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .padding(TranscriberTheme.spacing10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("actionPanel.empty")
    }
}

/// A Menu panel group title, with an optional quieter note after it that says what the group is.
struct TranscriberActionSectionHeader: View {
    let title: String
    var note: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
            // A title with a note reads one step brighter so the two words stay apart. A plain
            // title keeps the Menu panel's quiet header ink.
            Text(title)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(note == nil ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary)
            if let note {
                Text(note)
                    .font(TranscriberTheme.metadataRegular())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
        }
        .lineLimit(1)
        .truncationMode(.tail)
        .padding(.horizontal, TranscriberTheme.spacing10)
        .padding(.top, TranscriberTheme.spacing6)
        .padding(.bottom, TranscriberTheme.spacing3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The notice part: a quiet callout above the list with a close button. The filter keeps focus,
/// so the close button is a pointer and VoiceOver control only.
struct TranscriberActionPanelNoticeView: View {
    let notice: TranscriberActionPanelNotice
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing10) {
            (Text(notice.title).foregroundStyle(TranscriberTheme.textPrimary).fontWeight(.semibold)
                + Text(" " + notice.message).foregroundStyle(TranscriberTheme.textSecondary))
                .font(TranscriberTheme.caption())
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onDismiss) {
                TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: rem(18), height: rem(18))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Dismiss tip")
            .accessibilityLabel("Dismiss tip")
        }
        .padding(TranscriberTheme.spacing10)
        .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .padding(.horizontal, rem(TranscriberListMetrics.actionPanelPadding + 2))
        .padding(.top, rem(TranscriberListMetrics.actionPanelPadding + 2))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("actionPanel.notice")
    }
}

/// The preview part under the list: what the highlighted row reads and what it inserts, so the
/// list rows stay one line of description each.
struct TranscriberActionPanelPreview: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
            Text(text)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, TranscriberTheme.spacing14)
                .padding(.vertical, TranscriberTheme.spacing10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TranscriberTheme.backgroundHover)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Preview, " + title + ". " + text)
        .accessibilityIdentifier("actionPanel.preview")
    }
}

/// Where a screen's Command-K panel opens: under the header action bar, so the panel drops from
/// the Actions button that opened it, or over the foot of a panel whose bar stays at the bottom.
extension TranscriberActionBarPlacement {
    var panelAlignment: Alignment { isHeader ? .topTrailing : .bottomTrailing }
}

extension View {
    /// The panel's inset from the screen edges beside the bar that opened it.
    func transcriberActionPanelInset(_ placement: TranscriberActionBarPlacement = .header) -> some View {
        self
            .padding(.trailing, TranscriberTheme.spacing8)
            .padding(placement.isHeader ? .top : .bottom, TranscriberTheme.spacing6)
    }
}

/// The Command-K panel under the trailing end of a screen's header bar, or over the foot of a
/// panel that keeps its bar at the bottom, with a click-away layer that closes it and a query
/// change that clears the selection.
struct TranscriberActionPanelOverlay: View {
    var pageTitle: String? = nil
    let sections: [TranscriberActionSection]
    let selectedID: String?
    @Binding var query: String
    var onQueryChanged: () -> Void = {}
    let onRun: (TranscriberAction) -> Void
    var onDismiss: () -> Void = {}
    /// The bar that opened the panel, which decides the corner it opens from.
    var placement: TranscriberActionBarPlacement = .header

    var body: some View {
        ZStack(alignment: placement.panelAlignment) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { onDismiss() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: pageTitle,
                sections: sections,
                selectedID: selectedID,
                query: $query,
                onRun: onRun
            )
            .transcriberActionPanelInset(placement)
        }
        .onChange(of: query) { _, _ in onQueryChanged() }
    }
}


// MARK: - 8. BLOCK ACTION MENU MODEL
/// The shared block action menu of the notes editor, expressed in `TranscriberActionSection` so it
/// draws through `TranscriberActionPanel` like every other menu. The block-specific work stays in
/// the editor. This model owns the rows, glyphs, keys and subpages.
enum TranscriberBlockActionMenu {
    static let width: CGFloat = NotesEditorMetrics.blockMenuWidth
    static let searchPlaceholder = "Search actions"
    static let turnIntoPanelWidth: CGFloat = NotesEditorMetrics.turnIntoPanelWidth

    static let turnIntoID = "block.turnInto"
    static let colorID = "block.color"
    static let duplicateID = "block.duplicate"
    static let moveToID = "block.moveTo"
    static let copyLinkID = "block.copyLink"
    static let deleteID = "block.delete"
    static let askID = "block.ask"
    static let improveID = "block.improve"
    static let moreTypesID = "block.moreTypes"

    static func turnIntoSection(perform: @escaping (String) -> Void = { _ in }) -> TranscriberActionSection {
        let moreTypes = TranscriberActionSection(id: "turn-into-more", actions: [
            TranscriberAction(id: "turn-into-codeBlock", title: "Code block", symbol: "chevron.left.forwardslash.chevron.right",
                         badges: [TranscriberActionBadge(text: "```")]) { perform("turn-into-codeBlock") },
            TranscriberAction(id: "turn-into-toggle", title: "Toggle", symbol: "arrowtriangle.right") { perform("turn-into-toggle") },
            TranscriberAction(id: "turn-into-divider", title: "Divider", symbol: "minus",
                         badges: [TranscriberActionBadge(text: "---")]) { perform("turn-into-divider") },
        ])
        let rows: [TranscriberAction] = [
            TranscriberAction(id: "turn-into-text", title: "Text", symbol: "textformat") { perform("turn-into-text") },
            TranscriberAction(id: "turn-into-heading1", title: "H1 Heading 1", symbol: "", badges: [TranscriberActionBadge(text: "#")]) { perform("turn-into-heading1") },
            TranscriberAction(id: "turn-into-heading2", title: "H2 Heading 2", symbol: "", badges: [TranscriberActionBadge(text: "##")]) { perform("turn-into-heading2") },
            TranscriberAction(id: "turn-into-heading3", title: "H3 Heading 3", symbol: "", badges: [TranscriberActionBadge(text: "###")]) { perform("turn-into-heading3") },
            TranscriberAction(id: "turn-into-bulleted", title: "Bulleted list", symbol: "list.bullet", badges: [TranscriberActionBadge(text: "-")]) { perform("turn-into-bulleted") },
            TranscriberAction(id: "turn-into-numbered", title: "Numbered list", symbol: "list.number", badges: [TranscriberActionBadge(text: "1.")]) { perform("turn-into-numbered") },
            TranscriberAction(id: "turn-into-todo", title: "To-do", symbol: "checklist", badges: [TranscriberActionBadge(text: "[]")]) { perform("turn-into-todo") },
            TranscriberAction(id: "turn-into-quote", title: "Quote", symbol: "text.quote") { perform("turn-into-quote") },
            TranscriberAction(id: "turn-into-callout", title: "Callout", symbol: "exclamationmark.bubble") { perform("turn-into-callout") },
            TranscriberAction(id: moreTypesID, title: "More types", symbol: "", children: [moreTypes]) { perform(moreTypesID) },
        ]
        return TranscriberActionSection(id: "turn-into-page", actions: rows)
    }

    static func colorSection(colors: [NotesTextColor] = NotesTextColor.allCases,
                             perform: @escaping (String) -> Void = { _ in }) -> TranscriberActionSection {
        let rows = colors.map { color in
            TranscriberAction(id: "color-\(color.rawValue)", title: color.title, symbol: "circle.fill",
                         searchTerms: "color \(color.rawValue)") { perform("color-\(color.rawValue)") }
        }
        return TranscriberActionSection(id: "color-page", actions: rows)
    }

    static func moveToSection(targets: [NotesBlockInteractions.MoveTarget],
                              perform: @escaping (String) -> Void = { _ in }) -> TranscriberActionSection {
        let rows = targets.enumerated().map { index, target in
            TranscriberAction(id: "move-\(index)", title: target.title, symbol: target.ownerSlug == nil ? "arrow.up.arrow.down" : "person") {
                perform("move-\(index)")
            }
        }
        return TranscriberActionSection(id: "move-page", actions: rows)
    }

    static func rootSections(
        turnInto: [TranscriberActionSection]? = nil,
        color: [TranscriberActionSection]? = nil,
        moveTo: [TranscriberActionSection]? = nil,
        canTurnInto: Bool = true,
        canColor: Bool = true,
        canDuplicate: Bool = true,
        canMoveTo: Bool = true,
        canCopyLink: Bool = true,
        canDelete: Bool = true,
        canAsk: Bool = true,
        canImprove: Bool = true,
        perform: @escaping (String) -> Void = { _ in }
    ) -> [TranscriberActionSection] {
        let turnChildren = turnInto ?? [turnIntoSection(perform: perform)]
        let colorChildren = color ?? [colorSection(perform: perform)]
        let moveChildren = moveTo ?? [moveToSection(targets: [], perform: perform)]
        let first = TranscriberActionSection(id: "block.transform", actions: [
            TranscriberAction(id: turnIntoID, title: "Turn into", symbol: "arrow.left.arrow.right",
                         isEnabled: canTurnInto, children: turnChildren) { perform(turnIntoID) },
            TranscriberAction(id: colorID, title: "Color", symbol: "paintbrush",
                         isEnabled: canColor, children: colorChildren) { perform(colorID) },
        ])
        let second = TranscriberActionSection(id: "block.edit", actions: [
            TranscriberAction(id: duplicateID, title: "Duplicate", symbol: "doc.on.doc",
                         shortcut: TranscriberShortcut("d", .command), isEnabled: canDuplicate) { perform(duplicateID) },
            TranscriberAction(id: moveToID, title: "Move to", symbol: "arrow.turn.down.right",
                         shortcut: TranscriberShortcut("m", [.shift, .command]), isEnabled: canMoveTo,
                         children: moveChildren) { perform(moveToID) },
            TranscriberAction(id: copyLinkID, title: "Copy link to block", symbol: "link",
                         shortcut: TranscriberShortcut("l", [.option, .command]), isEnabled: canCopyLink) { perform(copyLinkID) },
            TranscriberAction(id: deleteID, title: "Delete", symbol: "trash", shortcut: TranscriberShortcut(key: .delete),
                         role: .destructive, isEnabled: canDelete) { perform(deleteID) },
        ])
        let third = TranscriberActionSection(id: "block.ask", actions: [
            TranscriberAction(id: askID, title: "Ask about this block", symbol: "bubble.left",
                         shortcut: TranscriberShortcut("j", .command), isEnabled: canAsk) { perform(askID) },
            TranscriberAction(id: improveID, title: "Improve", symbol: "sparkle",
                         shortcut: TranscriberShortcut("i", [.option, .command]), isEnabled: canImprove) { perform(improveID) },
        ])
        return [first, second, third]
    }
}

// MARK: - 9. SLASH INSERTER MODEL
/// The two-column slash inserter built on the shared action panel. Its groups, row copy and
/// badges are shared between the editor, the tests and the component gallery.
enum TranscriberSlashInserterModel {
    static let width: CGFloat = NotesEditorMetrics.slashPanelWidth
    static let searchPlaceholder = "Search blocks"
    static let timestampID = "slash-timestamp"
    static let actionItemID = "slash-action-item"
    static let transcriptID = "slash-transcript"

    static func leftSections(timeLabel: String,
                             people: [String],
                             excerptSections: [TranscriberActionSection]? = nil,
                             perform: @escaping (String) -> Void = { _ in }) -> [TranscriberActionSection] {
        let ownerRows = people.map { person in
            let slug = NotesTaskMetadata.slug(for: person)
            return TranscriberAction(id: "slash-owner-\(slug)", title: person, symbol: "person") {
                perform("slash-owner-\(slug)")
            }
        }
        let ownerChildren = [TranscriberActionSection(id: "slash-owners", title: "People", actions: ownerRows)]
        let transcriptChildren = excerptSections ?? [TranscriberActionSection(id: "slash-excerpts", actions: [])]
        let meeting = TranscriberActionSection(id: "slash.meeting", title: "Meeting", actions: [
            TranscriberAction(id: timestampID, title: "Insert timestamp", symbol: "clock",
                         valueText: timeLabel.isEmpty ? nil : timeLabel) { perform(timestampID) },
            TranscriberAction(id: actionItemID, title: "Action item for…", symbol: "person.badge.plus",
                         children: ownerChildren) { perform(actionItemID) },
            TranscriberAction(id: transcriptID, title: "Insert from transcript", symbol: "waveform",
                         children: transcriptChildren) { perform(transcriptID) },
        ])
        let text = TranscriberActionSection(id: "slash.text", title: "Text", actions: [
            TranscriberAction(id: "slash-text", title: "Text", symbol: "text") { perform("slash-text") },
            TranscriberAction(id: "slash-h1", title: "H1 Heading 1", symbol: "", badges: [TranscriberActionBadge(text: "#")]) { perform("slash-h1") },
            TranscriberAction(id: "slash-h2", title: "H2 Heading 2", symbol: "", badges: [TranscriberActionBadge(text: "##")]) { perform("slash-h2") },
            TranscriberAction(id: "slash-h3", title: "H3 Heading 3", symbol: "", badges: [TranscriberActionBadge(text: "###")]) { perform("slash-h3") },
        ])
        return [meeting, text]
    }

    static func rightSections(perform: @escaping (String) -> Void = { _ in }) -> [TranscriberActionSection] {
        let lists = TranscriberActionSection(id: "slash.lists", title: "Lists", actions: [
            TranscriberAction(id: "slash-bulleted", title: "Bulleted list", symbol: "list.bullet", badges: [TranscriberActionBadge(text: "-")]) { perform("slash-bulleted") },
            TranscriberAction(id: "slash-numbered", title: "Numbered list", symbol: "list.number", badges: [TranscriberActionBadge(text: "1.")]) { perform("slash-numbered") },
            TranscriberAction(id: "slash-todo", title: "To-do", symbol: "checklist", badges: [TranscriberActionBadge(text: "[]")]) { perform("slash-todo") },
        ])
        let other = TranscriberActionSection(id: "slash.other", title: "Other blocks", actions: [
            TranscriberAction(id: "slash-quote", title: "Quote", symbol: "text.quote", badges: [TranscriberActionBadge(text: ">")]) { perform("slash-quote") },
            TranscriberAction(id: "slash-callout", title: "Callout", symbol: "exclamationmark.bubble") { perform("slash-callout") },
            TranscriberAction(id: "slash-code", title: "Code block", symbol: "chevron.left.forwardslash.chevron.right",
                         badges: [TranscriberActionBadge(text: "```")]) { perform("slash-code") },
            TranscriberAction(id: "slash-toggle", title: "Toggle", symbol: "arrowtriangle.right") { perform("slash-toggle") },
            TranscriberAction(id: "slash-divider", title: "Divider", symbol: "minus", badges: [TranscriberActionBadge(text: "---")]) { perform("slash-divider") },
        ])
        return [lists, other]
    }

    static func columns(timeLabel: String,
                        people: [String],
                        excerptSections: [TranscriberActionSection]? = nil,
                        query: String = "",
                        perform: @escaping (String) -> Void = { _ in }) -> [[TranscriberActionSection]] {
        let left = TranscriberActionPanelLogic.filtered(leftSections(timeLabel: timeLabel, people: people,
                                                               excerptSections: excerptSections, perform: perform),
                                                   query: query)
        let right = TranscriberActionPanelLogic.filtered(rightSections(perform: perform), query: query)
        return [left, right]
    }

    static func command(for actionID: String) -> NotesSlashCommand? {
        switch actionID {
        case timestampID: return .timestamp
        case actionItemID: return .actionItem
        case transcriptID: return .transcript
        case "slash-text": return .block(.text)
        case "slash-h1": return .block(.heading1)
        case "slash-h2": return .block(.heading2)
        case "slash-h3": return .block(.heading3)
        case "slash-bulleted": return .block(.bulletedList)
        case "slash-numbered": return .block(.numberedList)
        case "slash-todo": return .block(.todo)
        case "slash-quote": return .block(.quote)
        case "slash-callout": return .block(.callout)
        case "slash-code": return .block(.codeBlock)
        case "slash-toggle": return .block(.toggle)
        case "slash-divider": return .block(.divider)
        default:
            if actionID.hasPrefix("slash-owner-") {
                return .actionItemFor(String(actionID.dropFirst("slash-owner-".count)))
            }
            return nil
        }
    }
}
