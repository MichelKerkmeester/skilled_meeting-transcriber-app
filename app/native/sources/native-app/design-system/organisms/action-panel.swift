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
    /// True for the one command under a list of switches, such as Add tag: where the panel draws
    /// its mark column the symbol stands there, under the ticks, instead of in a second column.
    var symbolInMarkColumn = false
    var shortcut: TranscriberShortcut? = nil
    var role: Role = .normal
    var isEnabled = true
    /// Drawn but never matched by the panel: a menu item runs the same command with this key.
    var shortcutIsMenuOwned = false
    /// A second page the action opens instead of running, such as the folder list of a move.
    var children: [TranscriberActionSection]? = nil
    /// False when the children page is a short choice that needs no filter, so a hosted menu
    /// shows the field there only once a letter is typed.
    var filtersPage: Bool = true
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
    /// The hue of the state a row reports, such as Interrupted. Its word and glyph keep it,
    /// undimmed, although nothing runs the row.
    var stateTone: TranscriberStatusTone? = nil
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
    /// True when the value names the step the whole row runs, such as Download, so the row draws
    /// it as an outlined button rather than a bare word.
    var valueIsStep = false
    /// Words to mark in the row title and subtitle with the shared search highlight.
    var highlightTerms: [String] = []
    /// Whether the row marks the panel's typed filter query, as searchable skill rows do.
    var highlightsQuery = false
    /// The person a row stands for. Their initials take the place of the symbol.
    var avatarName: String? = nil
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

/// How the filter field of an opened page asks, is named and answers a word that finds nothing.
struct TranscriberPageSearch: Equatable {
    let placeholder: String
    let label: String
    let emptyMessage: String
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
    /// A list long enough to search from the start, such as every folder path, so its panel shows
    /// the filter field at once instead of after the first typed letter.
    var isSearchable: Bool = false
    /// The search words of the page this section opens, when they differ from the shared ones. The
    /// panel reads them from the page's first section, before a typed word filters the rows.
    var pageSearch: TranscriberPageSearch? = nil
}

/// The part of a panel list that shows at once: the height of its whole rows in unzoomed points,
/// and whether more rows follow below them.
struct TranscriberActionPanelListFit: Equatable {
    let rowsHeight: CGFloat
    let continues: Bool
}

/// The edges of one drawn row, in points from the top of the list.
struct TranscriberActionPanelRowEdge: Equatable {
    let id: String
    let maxY: CGFloat
    var minY: CGFloat? = nil
}

/// Where one row starts and ends, in unzoomed points from the top of the list.
struct TranscriberActionPanelRowSpan: Equatable {
    let top: CGFloat
    let bottom: CGFloat
}

enum TranscriberActionPanelLogic {
    /// The longest value of a row that is never shortened. A longer one, such as a model or a
    /// device name, gives way to the title in a tight row.
    static let wholeValueLength = 10

    static func keepsValueWhole(_ value: String) -> Bool { value.count <= wholeValueLength }

    /// Centers the selected row in the panel's scroll view, so keyboard movement always brings
    /// a whole row into view and never leaves the next command as a sliver at the edge.
    static let selectedRowScrollAnchor: UnitPoint = .center

    /// The room a panel has under or over its bar, in unzoomed points, from the height on screen
    /// of the surface it hangs over. `covered` is the part of that height, from the top and in
    /// drawn points, that the panel has to leave in sight.
    static func room(surfaceHeight: CGFloat, covered: CGFloat = 0, metrics: TranscriberMetrics = .live) -> CGFloat {
        (surfaceHeight - covered - metrics.spacing6 - metrics.rem(TranscriberMenuPanelLayout.margin)) / metrics.rem(1)
    }

    /// How far down from the top of its surface a panel starts so a bar stays in sight, such as the
    /// recording bar with its Stop button. Both frames are in the window's coordinates.
    static func covered(by bar: CGRect?, surface: CGRect) -> CGFloat {
        guard let bar, bar.maxY > surface.minY, bar.minY < surface.maxY else { return 0 }
        return min(bar.maxY, surface.maxY) - surface.minY
    }

    /// The list viewport height in unzoomed points. Without a cap it keeps the shared 340 point
    /// scroll cap, less any footer reserve. A host that bounds the whole panel passes its height so
    /// the filter field, back row, preview and footer stay visible while only the list scrolls.
    /// A host that only knows the room between the anchor and the window edge passes `roomCap`:
    /// the list then grows into it, up to 560 points, or is cut to it where it is short of the
    /// shared cap, so a menu never runs past the edge it was measured against.
    /// A panel drawn inside the window cannot pass the window's edge, so its host also passes
    /// `limit`, the height the whole panel really has, and the list is cut to it.
    static func listHeight(maximumHeight: CGFloat?, roomCap: CGFloat? = nil, limit: CGFloat? = nil,
                           showsFilterField: Bool, hasBackRow: Bool, hasPreview: Bool, footerReserved: CGFloat,
                           noticeReserved: CGFloat = 0) -> CGFloat {
        let sharedCap = TranscriberListMetrics.actionPanelScrollCap - footerReserved
        var chrome = footerReserved
        if showsFilterField { chrome += TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline }
        if hasBackRow { chrome += TranscriberListMetrics.actionPanelBackRowHeight }
        if hasPreview { chrome += TranscriberListMetrics.actionPanelPreviewHeight }
        let height: CGFloat
        if let maximumHeight {
            height = max(TranscriberListMetrics.minimumActionPanelListHeight, maximumHeight - chrome)
        } else if let roomCap {
            height = max(TranscriberListMetrics.minimumActionPanelListHeight,
                         min(roomCap - chrome - noticeReserved, TranscriberListMetrics.actionPanelRoomCap))
        } else {
            height = sharedCap
        }
        guard let limit else { return height }
        return min(height, max(TranscriberListMetrics.minimumActionPanelListHeight, limit - chrome - noticeReserved))
    }

    /// Whether the rest of a longer list fits once the list also takes the More below line's place.
    static func listEndIsInView(end: CGFloat, rowsHeight: CGFloat) -> Bool {
        // A point of slack, so rounding at the very end does not bring the line back.
        end <= rowsHeight + TranscriberListMetrics.actionPanelMoreHeight + TranscriberListMetrics.actionPanelHairline
    }

    /// Whether a list whose content ends at `end` has nothing left below. It is asked of the fit of
    /// this moment: the first fit of a panel is an estimate, and an answer kept from it would cut
    /// the last row once the drawn rows are known. A list that does not continue has no line to drop.
    static func showsListEnd(end: CGFloat, fit: TranscriberActionPanelListFit) -> Bool {
        fit.continues && listEndIsInView(end: end, rowsHeight: fit.rowsHeight)
    }

    /// The height of the list's viewport. A longer list stands on whole rows over its More below
    /// line. Once its end is in view there is nothing more to say, so the rows may take the line's
    /// place too. The viewport then starts on a row's top edge, so it is as high as the rows from
    /// there to the end. Without the rows it takes the whole of the line's place.
    static func viewportHeight(_ fit: TranscriberActionPanelListFit, showsListEnd: Bool,
                               spans: [TranscriberActionPanelRowSpan] = []) -> CGFloat {
        guard fit.continues, showsListEnd else { return fit.rowsHeight }
        let room = fit.rowsHeight + TranscriberListMetrics.actionPanelMoreHeight
        guard let last = spans.map(\.bottom).max(),
              let top = endViewTop(spans: spans, rowsHeight: fit.rowsHeight) else { return room }
        return min(last + TranscriberListMetrics.actionPanelPadding - top, room)
    }

    /// Where every row starts and ends, in list order: by the drawn edges once they belong to these
    /// rows, else by the shared heights.
    static func rowSpans(of sections: [TranscriberActionSection],
                         measured: [TranscriberActionPanelRowEdge] = []) -> [TranscriberActionPanelRowSpan] {
        let actions = flattened(sections)
        let bottoms = edges(of: sections, measured: measured)
        let isDrawn = measured.map(\.id) == actions.map(\.id)
        return actions.indices.map { index in
            let height = actions[index].subtitle == nil
                ? TranscriberListMetrics.actionPanelRowHeight : TranscriberListMetrics.actionPanelTwoLineRowHeight
            let top = isDrawn ? measured[index].minY : nil
            return TranscriberActionPanelRowSpan(top: top ?? bottoms[index] - height, bottom: bottoms[index])
        }
    }

    /// The rows and section titles of columns side by side, each column measured from the same
    /// top. A title stands in the spans beside its rows, so a cut between columns can end above
    /// a title or below it whole, never through it.
    static func columnSpans(of columns: [[TranscriberActionSection]],
                            measured: [TranscriberActionPanelRowEdge] = []) -> [TranscriberActionPanelRowSpan] {
        columns.flatMap { column in
            let ids = Set(flattened(column).map(\.id))
            let columnMeasured = measured.filter { ids.contains($0.id) }
            return rowSpans(of: column, measured: columnMeasured)
                + headerSpans(of: column, measured: columnMeasured)
        }
    }

    /// Where the section titles of one column stand, by the drawn rows once they are known, else
    /// by the shared header height the row edges count with.
    static func headerSpans(of sections: [TranscriberActionSection],
                            measured: [TranscriberActionPanelRowEdge] = []) -> [TranscriberActionPanelRowSpan] {
        let actions = flattened(sections)
        let isDrawn = measured.map(\.id) == actions.map(\.id)
        var y = TranscriberListMetrics.actionPanelPadding
        var spans: [TranscriberActionPanelRowSpan] = []
        var actionIndex = 0
        for (index, section) in sections.enumerated() {
            if index > 0 { y += TranscriberListMetrics.actionPanelHairline + 2 * TranscriberContextMenuLayout.dividerPadding }
            if !(section.title ?? "").isEmpty {
                let drawnBottom = isDrawn && actions.indices.contains(actionIndex) ? measured[actionIndex].minY : nil
                let bottom = drawnBottom ?? y + TranscriberContextMenuLayout.headerHeight
                spans.append(TranscriberActionPanelRowSpan(top: bottom - TranscriberContextMenuLayout.headerHeight,
                                                           bottom: bottom))
                y = bottom
            }
            for action in section.actions {
                y += action.subtitle == nil ? TranscriberListMetrics.actionPanelRowHeight : TranscriberListMetrics.actionPanelTwoLineRowHeight
                actionIndex += 1
            }
        }
        return spans
    }

    /// Whether a list can be cut at `y` without cutting a row. Half a point of rounding is no cut.
    static func cutsNoRow(at y: CGFloat, spans: [TranscriberActionPanelRowSpan]) -> Bool {
        !spans.contains { $0.top < y - 0.5 && $0.bottom > y + 0.5 }
    }

    /// How columns side by side fit under `cap`. Their rows end at different heights, so a longer
    /// page stops on the lowest row end that cuts no row or title of either column. The room
    /// under that end keeps a place for the fade and the More below line, so nothing rests half
    /// under the fade at rest.
    static func columnFit(spans: [TranscriberActionPanelRowSpan], cap: CGFloat) -> TranscriberActionPanelListFit {
        guard let last = spans.map(\.bottom).max(), last > cap else {
            return TranscriberActionPanelListFit(rowsHeight: cap, continues: false)
        }
        let room = cap - TranscriberListMetrics.actionPanelFadeHeight - TranscriberListMetrics.actionPanelMoreHeight
        let line = spans.map(\.bottom).filter { $0 <= room && cutsNoRow(at: $0, spans: spans) }.max()
        return TranscriberActionPanelListFit(rowsHeight: line ?? room, continues: true)
    }

    /// The top edge of the first whole row in the view that holds the end of a longer list.
    static func endViewTop(spans: [TranscriberActionPanelRowSpan], rowsHeight: CGFloat) -> CGFloat? {
        guard let last = spans.map(\.bottom).max() else { return nil }
        let end = last + TranscriberListMetrics.actionPanelPadding
        return spans.map(\.top).filter {
            listEndIsInView(end: end - $0, rowsHeight: rowsHeight) && cutsNoRow(at: $0, spans: spans)
        }.min()
    }

    /// The row a list that opens puts at its top, so the row `id` shows near its middle between
    /// whole rows, or with the rows up to the end. Nil where that row shows from the top.
    static func openingRowID(_ id: String?, in sections: [TranscriberActionSection],
                             spans: [TranscriberActionPanelRowSpan], rowsHeight: CGFloat) -> String? {
        let actions = flattened(sections)
        guard endsBelowFold(id, in: sections, edges: spans.map(\.bottom), rowsHeight: rowsHeight),
              let index = actions.firstIndex(where: { $0.id == id }), spans.indices.contains(index) else { return nil }
        let row = spans[index]
        let wanted = (row.top + row.bottom - rowsHeight) / 2
        var first = (0...index).filter { row.bottom - spans[$0].top <= rowsHeight }
            .min { abs(spans[$0].top - wanted) < abs(spans[$1].top - wanted) } ?? index
        if let top = endViewTop(spans: spans, rowsHeight: rowsHeight),
           let endFirst = spans.firstIndex(where: { $0.top == top }) {
            first = min(first, endFirst)
        }
        return actions[first].id
    }

    /// A child page is already headed by its own name, so a group that repeats it draws no title.
    static func withoutRepeatedTitle(_ sections: [TranscriberActionSection],
                                     pageTitle: String) -> [TranscriberActionSection] {
        sections.map { section in
            guard section.title == pageTitle else { return section }
            var untitled = section
            untitled.title = nil
            return untitled
        }
    }

    /// The expected bottom edge of every row in unzoomed points from the top of the list, counted
    /// from the shared row, title and divider heights before the panel has drawn them.
    static func rowEdges(of sections: [TranscriberActionSection]) -> [CGFloat] {
        var y = TranscriberListMetrics.actionPanelPadding
        var edges: [CGFloat] = []
        for (index, section) in sections.enumerated() {
            if index > 0 { y += TranscriberListMetrics.actionPanelHairline + 2 * TranscriberContextMenuLayout.dividerPadding }
            if !(section.title ?? "").isEmpty { y += TranscriberContextMenuLayout.headerHeight }
            for action in section.actions {
                y += action.subtitle == nil ? TranscriberListMetrics.actionPanelRowHeight : TranscriberListMetrics.actionPanelTwoLineRowHeight
                edges.append(y)
            }
        }
        return edges
    }

    /// How rows with these bottom edges fit under `cap`. A list whose last row is whole keeps the
    /// cap and shows no cue. A longer one stops on the last whole row that leaves room for the More
    /// below line, so the panel never opens on a sliced row and always says that the list goes on.
    static func listFit(edges: [CGFloat], cap: CGFloat) -> TranscriberActionPanelListFit {
        guard let last = edges.last, last > cap else {
            return TranscriberActionPanelListFit(rowsHeight: cap, continues: false)
        }
        let room = cap - TranscriberListMetrics.actionPanelMoreHeight
        return TranscriberActionPanelListFit(rowsHeight: edges.last { $0 <= room } ?? room, continues: true)
    }

    /// The edges to fit: the drawn ones once they belong to these rows, else the expected ones.
    /// Titles and wrapped descriptions make a drawn row taller than its shared height.
    static func edges(of sections: [TranscriberActionSection], measured: [TranscriberActionPanelRowEdge]) -> [CGFloat] {
        measured.map(\.id) == flattened(sections).map(\.id) ? measured.map(\.maxY) : rowEdges(of: sections)
    }

    /// Whether a list that opens has to scroll to show its selected row: that row ends below the
    /// rows that show at the top.
    static func endsBelowFold(_ id: String?, in sections: [TranscriberActionSection], edges: [CGFloat],
                              rowsHeight: CGFloat) -> Bool {
        guard let id, let index = flattened(sections).firstIndex(where: { $0.id == id }),
              edges.indices.contains(index) else { return false }
        return edges[index] > rowsHeight
    }

    /// The height the list part takes before it is measured, for the hosts that place a panel.
    static func estimatedListHeight(of sections: [TranscriberActionSection],
                                    cap: CGFloat = TranscriberListMetrics.actionPanelScrollCap) -> CGFloat {
        let edges = rowEdges(of: sections)
        let fit = listFit(edges: edges, cap: cap)
        if fit.continues { return fit.rowsHeight + TranscriberListMetrics.actionPanelMoreHeight }
        return min((edges.last ?? TranscriberListMetrics.actionPanelPadding) + TranscriberListMetrics.actionPanelPadding, cap)
    }

    /// Whether a list drawn `contentHeight` tall goes on below the edge it is cut at. Half a
    /// point of rounding is not a row.
    static func hasRowsBelow(contentHeight: CGFloat, visibleBottom: CGFloat) -> Bool {
        contentHeight - visibleBottom > 1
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

    /// The width a panel takes under a host's cap and the visible width, in unzoomed points. The
    /// cap wins, and the panel also stays 16 u inside the visible width it is given in drawn
    /// points, so no word or key cap is cut at the window edge. A nil cap keeps the shared width.
    static func cappedWidth(maximum: CGFloat?, visibleWidth: CGFloat, metrics: TranscriberMetrics = .live) -> CGFloat {
        guard let maximum else { return TranscriberListMetrics.actionPanelWidth }
        let room = max(visibleWidth - 2 * metrics.rem(TranscriberActionPanelMetrics.windowEdgeRoom), 0)
        return min(metrics.rem(maximum), room) / metrics.rem(1)
    }

    /// A list of everyone in People can run to many hundreds of rows. Past a hundred only the rows in
    /// view are built, and such a list always fills the panel, so its height needs no exact count.
    static func drawsLazily(_ sections: [TranscriberActionSection]) -> Bool {
        sections.reduce(0) { $0 + $1.actions.count } > 100
    }

    /// The enabled action that answers a shortcut. A shortcut a menu item owns is left to the menu.
    static func action(for shortcut: TranscriberShortcut, in sections: [TranscriberActionSection]) -> TranscriberAction? {
        flattened(sections).first { $0.shortcut == shortcut && $0.isEnabled && !$0.shortcutIsMenuOwned }
    }

    /// The first action that can run, which the panel selects when it opens or its filter changes.
    static func firstEnabledID(in sections: [TranscriberActionSection]) -> String? {
        flattened(sections).first(where: \.isEnabled)?.id
    }

    /// The row that holds the current pick of a choice, so a menu opened on it starts its keyboard
    /// focus there and accepting with Return keeps the current choice. Only a radio section or a
    /// chosen row says that. A check mark anywhere else is a switch, which Return would turn off.
    static func checkedID(in sections: [TranscriberActionSection]) -> String? {
        for section in sections {
            if let current = section.actions.first(where: {
                $0.isEnabled && ($0.isChosen || (section.kind == .radio && $0.mark == .on))
            }) { return current.id }
        }
        return nil
    }

    /// The row a list highlights before anyone moved in it. A page of choices starts at its
    /// current one, so Return never changes a pick that was only looked at. A first list does so
    /// only when nothing but groups of choices stands before that row: a list that opens with
    /// commands, such as Command-K, keeps Return on its first command although a view or period
    /// further down is marked. Switches have no current one and start at the top, as a list with
    /// a typed filter does.
    static func startID(in sections: [TranscriberActionSection], isPage: Bool = false, query: String) -> String? {
        guard query.isEmpty, let current = checkedID(in: sections),
              isPage || onlyChoicesBefore(current, in: sections) else { return firstEnabledID(in: sections) }
        return current
    }

    /// Whether every group before the one that holds `id` is a group of choices: a radio or check
    /// box group, or one with a chosen row.
    static func onlyChoicesBefore(_ id: String, in sections: [TranscriberActionSection]) -> Bool {
        sections.prefix { section in !section.actions.contains { $0.id == id } }
            .allSatisfy { $0.kind != .plain || $0.actions.contains(where: \.isChosen) }
    }

    /// A step is a button, taller than a line of text. Beside a title and a description it
    /// stands after both of them instead of on the title line.
    static func stepStandsBesideText(_ action: TranscriberAction) -> Bool {
        action.valueIsStep && action.subtitle != nil && action.valueText?.isEmpty == false
    }

    /// The ink of a row's word or glyph: the hue of the state it reports, else dimmed while it
    /// is off, else coral for a destructive command and `resting` for any other.
    static func ink(of action: TranscriberAction, resting: Color) -> Color {
        if let tone = action.stateTone { return tone.ink }
        guard action.isEnabled else { return TranscriberTheme.textTertiary }
        return action.role == .destructive ? TranscriberTheme.destructiveText : resting
    }

    /// The effective mark of a row: the explicit mark, or a chosen flag on panels written
    /// before the mark column existed.
    static func mark(of action: TranscriberAction) -> TranscriberActionMark {
        action.mark == .none && action.isChosen ? .on : action.mark
    }

    /// Whether a row draws its symbol in the mark column. A row that carries a mark keeps it, and
    /// a panel without the column draws the symbol as any other row does.
    static func drawsSymbolInMarkColumn(_ action: TranscriberAction, showsMarkColumn: Bool) -> Bool {
        showsMarkColumn && action.symbolInMarkColumn && !action.symbol.isEmpty && mark(of: action) == .none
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
        var filtersPage = true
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
        guard let page = pages.last else { return root }
        return TranscriberActionPanelLogic.withoutRepeatedTitle(page.sections, pageTitle: page.title)
    }

    func visibleSections(root: [TranscriberActionSection]) -> [TranscriberActionSection] {
        TranscriberActionPanelLogic.filtered(currentSections(root: root), query: query)
    }

    /// The highlighted action: the stored one while it is shown and enabled, else where the list starts.
    func selectedID(root: [TranscriberActionSection]) -> String? {
        let sections = visibleSections(root: root)
        if let selection, TranscriberActionPanelLogic.flattened(sections).contains(where: { $0.id == selection && $0.isEnabled }) {
            return selection
        }
        return TranscriberActionPanelLogic.startID(in: sections, isPage: !pages.isEmpty, query: query)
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

    /// Chooses a row inside its section. A row that opens a page keeps the panel open, a row of
    /// a staying-open section runs and keeps it open, such as a check box or a voice sample, and
    /// any other leaf row closes the panel and comes back for the screen to perform.
    mutating func choose(_ action: TranscriberAction, in section: TranscriberActionSection?) -> TranscriberAction? {
        guard action.isEnabled else { return nil }
        if action.children != nil { return run(action) }
        if let section, section.staysOpen {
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
            pages.append(Page(title: action.title.replacingOccurrences(of: "…", with: ""), sections: children,
                              filtersPage: action.filtersPage))
            query = ""
            selection = nil
            isOpen = true
            return nil
        }
        close()
        return action
    }

    /// Opens a page without running anything, as the Right arrow does for a row's detail.
    mutating func openPage(title: String, sections: [TranscriberActionSection], filtersPage: Bool = true) {
        pages.append(Page(title: title, sections: sections, parentSelection: selection, filtersPage: filtersPage))
        query = ""
        selection = nil
        isOpen = true
    }

    /// What a list key did to an open panel. The screen performs what comes back with it.
    enum KeyOutcome {
        case ignored, used
        case run(TranscriberAction)
        case alternate(TranscriberActionAlternate)
    }

    /// Routes one list key of a panel drawn inside its page: the arrows move the mark, Return and
    /// Space run it, Right opens its page, Left and Escape step back, Command-K closes, and the
    /// key a row shows runs that row.
    mutating func handle(_ command: TranscriberListCommand, root: [TranscriberActionSection]) -> KeyOutcome {
        guard isOpen else { return .ignored }
        let visible = visibleSections(root: root)
        let current = selectedID(root: root)
        let selected = TranscriberActionPanelLogic.flattened(visible).first { $0.id == current }
        switch command {
        case .moveUp, .shortcut(.upArrow):
            move(by: -1, root: root)
            return .used
        case .moveDown, .shortcut(.downArrow):
            move(by: 1, root: root)
            return .used
        case .activate, .shortcut(.returnKey), .shortcut(TranscriberShortcut(" ")):
            guard let selected else { return .used }
            let section = visible.first { section in section.actions.contains { $0.id == selected.id } }
            return choose(selected, in: section).map(KeyOutcome.run) ?? .used
        case .escape:
            back()
            return .used
        case .itemMenu:
            return .used
        case .shortcut(MeetingsBottomEdge.actionsShortcut):
            close()
            return .used
        case .shortcut(TranscriberShortcut(key: .returnKey, [.command])):
            guard let selected, selected.isEnabled, let alternate = selected.alternate else { return .used }
            close()
            return .alternate(alternate)
        case .shortcut(.rightArrow):
            guard let selected, selected.isEnabled else { return .used }
            if let detail = selected.detail {
                openPage(title: detail.title, sections: detail.sections)
            } else if let children = selected.children {
                openPage(title: selected.title.replacingOccurrences(of: "…", with: ""), sections: children,
                         filtersPage: selected.filtersPage)
            }
            return .used
        case .shortcut(.leftArrow):
            if !pages.isEmpty { back() }
            return .used
        case .shortcut(let shortcut):
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: currentSections(root: root)) else {
                return .ignored
            }
            return run(action).map(KeyOutcome.run) ?? .used
        }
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
                        panel: Binding<TranscriberActionPanelState>,
                        trailingInset: CGFloat? = nil) -> TranscriberActionPanelOverlay {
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
            onDismiss: { panel.wrappedValue.close() },
            trailingInset: trailingInset,
            listedSections: panel.wrappedValue.currentSections(root: root)
        )
    }
}

// MARK: - 7. ACTION PANEL
/// The panel's own lengths in unzoomed points.
private enum TranscriberActionPanelMetrics {
    static let markColumnWidth: CGFloat = 14
    static let iconColumnWidth: CGFloat = 15
    static let mixedMarkWidth: CGFloat = 8
    static let mixedMarkHeight: CGFloat = 2
    static let dismissBoxSide: CGFloat = 18
    /// What a capped panel keeps free on each side of the visible width.
    static let windowEdgeRoom: CGFloat = 16
}

extension TranscriberListMetrics {
    /// The most a list grows to where its panel has the room, and the fade at an edge that cuts
    /// a scrolled list.
    static let actionPanelRoomCap: CGFloat = 560
    static let actionPanelFadeHeight: CGFloat = 24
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
    /// The field's prompt on an opened page, for a menu that names its field alike on every page.
    var pagePlaceholder: String = "Search…"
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
    /// The field's VoiceOver name on an opened page. Nil names it after the page.
    var pageQueryLabel: String? = nil
    /// What the empty list says, naming what was searched, such as "No matching skills".
    var emptyMessage: String = TranscriberActionPanelEmpty.defaultMessage
    /// False for the List variant, which has no filter field, and for a context panel before
    /// the first typed character reveals it.
    var showsFilterField: Bool = true
    /// False for a list that opens while someone types in a text, such as the slash inserter, so the
    /// keys stay in that text and narrow the list from there.
    var focusesFilterField: Bool = true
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
    /// The height the whole panel may take where its host has the room, in unzoomed points. The
    /// list grows into it up to 560 points, and `maximumHeight` still wins. Nil takes the room
    /// that `transcriberActionPanelInset` measured.
    var roomCap: CGFloat? = nil
    /// Called when the pointer enters a row, so the pointer and the keyboard share one highlight.
    var onHover: ((String) -> Void)? = nil
    /// The rows before the typed filter, for a host that filters `sections` itself. Nil takes `sections`.
    var listedSections: [TranscriberActionSection]? = nil
    let onRun: (TranscriberAction) -> Void
    @Environment(\.transcriberActionPanelRoom) private var insetRoom
    @Environment(\.transcriberActionPanelLimit) private var insetLimit
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }
    @FocusState private var queryFocused: Bool
    @State private var noticeDismissed = false
    /// Where the list's content ends against its viewport, in unzoomed points.
    @State private var listEnd: CGFloat = .greatestFiniteMagnitude
    @State private var isScrolled = false
    /// The drawn row edges in unzoomed points, kept from the first drawing of a set of rows, so the
    /// panel holds its height while the selection moves and a selected description wraps.
    @State private var measuredEdges: [TranscriberActionPanelRowEdge] = []
    /// Names the whole list, for a scroll to its very end.
    private static let listContentID = "actionPanel.content"
    /// What the empty filter field asks for on the page that is open.
    var fieldPrompt: String { pageTitle == nil ? placeholder : pagePlaceholder }

    /// The rows the panel draws: the sections it is handed, filtered by the typed query. The
    /// overlay path filters before it hands them over; a direct draw filters here, so every
    /// picture of the panel proves the same filtering. A page is already headed by its own name,
    /// so a group that repeats it draws no title, whichever path hands the sections over.
    private var drawnSections: [TranscriberActionSection] {
        let filtered = TranscriberActionPanelLogic.filtered(sections, query: query)
        guard let pageTitle else { return filtered }
        return TranscriberActionPanelLogic.withoutRepeatedTitle(filtered, pageTitle: pageTitle)
    }

    /// The highlighted row's preview, shown while any listed row carries one.
    private var preview: (title: String, text: String)? {
        let rows = TranscriberActionPanelLogic.flattened(drawnSections)
        guard rows.contains(where: { $0.preview != nil }),
              let selected = rows.first(where: { $0.id == selectedID }), let text = selected.preview else { return nil }
        return (selected.title, text)
    }

    // Reserve the footer inside the same height the anchored presenter uses for placement.
    private var listCap: CGFloat {
        let hasFooter = footer != nil || footerActions != nil
        let reserved = hasFooter ? TranscriberListMetrics.actionPanelFooterHeight + TranscriberListMetrics.actionPanelHairline : 0
        let showsNotice = notice != nil && !noticeDismissed && pageTitle == nil
        // A tip and a header slot stand above the list, so a list that grows leaves them room.
        let above = (showsNotice ? TranscriberListMetrics.actionPanelNoticeHeight : 0)
            + (header != nil && pageTitle == nil ? TranscriberContextMenuLayout.headerHeight : 0)
        return TranscriberActionPanelLogic.listHeight(
            maximumHeight: maximumHeight, roomCap: roomCap ?? insetRoom, limit: insetLimit,
            showsFilterField: showsFilterField,
            hasBackRow: pageTitle != nil, hasPreview: preview != nil, footerReserved: reserved,
            noticeReserved: above)
    }

    private var rowSpans: [TranscriberActionPanelRowSpan] {
        guard let columnSections else {
            return TranscriberActionPanelLogic.rowSpans(of: drawnSections, measured: measuredEdges)
        }
        return TranscriberActionPanelLogic.columnSpans(
            of: columnSections.map { TranscriberActionPanelLogic.filtered($0, query: query) }, measured: measuredEdges)
    }

    /// The rows that show at once.
    private var listFit: TranscriberActionPanelListFit {
        guard columnSections == nil else { return TranscriberActionPanelLogic.columnFit(spans: rowSpans, cap: listCap) }
        return TranscriberActionPanelLogic.listFit(
            edges: TranscriberActionPanelLogic.edges(of: drawnSections, measured: measuredEdges), cap: listCap)
    }

    private func keyHint(_ footer: String) -> String {
        if drawnSections.isEmpty { return "Clear the search to see all choices" }
        if pageTitle != nil { return query.isEmpty ? "← Back   ↵ Choose" : "↵ Choose" }
        guard !query.isEmpty else { return footer }
        let selected = TranscriberActionPanelLogic.flattened(drawnSections).first { $0.id == selectedID }
        return selected?.alternate.map { "↵ Choose   ⌘↵ " + $0.title } ?? "↵ Choose"
    }

    /// Decided from every listed row, so typing a filter never moves the rows sideways.
    private var showsMarkColumn: Bool {
        TranscriberActionPanelLogic.showsMarkColumn(
            TranscriberActionPanelLogic.filtered(listedSections ?? sections, query: ""))
    }

    @ViewBuilder
    private var sectionRows: some View {
        if drawnSections.isEmpty {
            TranscriberActionPanelEmpty(message: emptyMessage)
        }
        ForEach(Array(drawnSections.enumerated()), id: \.element.id) { index, section in
            if index > 0 {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
                    .padding(.vertical, m.rem(TranscriberListMetrics.actionPanelPadding))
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
                    .measuresActionPanelRow(action.id)
            }
        }
    }

    var body: some View {
        let fit = listFit
        let showsListEnd = TranscriberActionPanelLogic.showsListEnd(end: listEnd, fit: fit)
        let viewport = TranscriberActionPanelLogic.viewportHeight(fit, showsListEnd: showsListEnd,
                                                                  spans: showsListEnd ? rowSpans : [])
        VStack(spacing: 0) {
            if let pageTitle {
                TranscriberActionPanelBackRow(title: pageTitle) { onBack?() }
            }
            if showsFilterField {
                TextField("", text: $query)
                    .textFieldStyle(.plain)
                    .focused($queryFocused)
                    .transcriberField(fieldPrompt, value: query,
                                 isFocused: queryFocused, font: m.callout(),
                                 accessibilityLabel: pageTitle.map { pageQueryLabel ?? $0 } ?? queryLabel, chrome: .bare,
                                 // The field scales its own height by the window, which the line below sets.
                                 minHeight: exempt ? 0 : nil)
                    .padding(.horizontal, m.spacing10)
                    .frame(height: m.rem(TranscriberListMetrics.actionPanelSearchHeight))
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
                        // Each column keeps the same room to the hairline as to the panel's edge, so
                        // a highlight never runs into the line between them.
                        HStack(alignment: .top, spacing: m.rem(TranscriberListMetrics.actionPanelPadding)) {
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
                                                .padding(.vertical, m.rem(TranscriberListMetrics.actionPanelPadding))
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
                                                .measuresActionPanelRow(action.id)
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(m.rem(TranscriberListMetrics.actionPanelPadding))
                        .measuresActionPanelList()
                        .id(Self.listContentID)
                    } else {
                        // Every row is measured, except in a list so long that only the rows in view are built.
                        Group {
                            if TranscriberActionPanelLogic.drawsLazily(drawnSections) {
                                LazyVStack(alignment: .leading, spacing: 0) { sectionRows }
                            } else {
                                VStack(alignment: .leading, spacing: 0) { sectionRows }
                            }
                        }
                        .padding(m.rem(TranscriberListMetrics.actionPanelPadding))
                        .measuresActionPanelList()
                        .id(Self.listContentID)
                    }
                }
                .coordinateSpace(name: TranscriberActionPanelListEndKey.space)
                .onPreferenceChange(TranscriberActionPanelListEndKey.self) { end in
                    // An end further off than any list is tall reads the same everywhere, so a long
                    // list scrolls without drawing the panel anew on every step.
                    let farthest = max(listCap, TranscriberListMetrics.actionPanelRoomCap) * 2
                    let unzoomed = min(end / m.rem(1), farthest)
                    if unzoomed != listEnd { listEnd = unzoomed }
                }
                .onPreferenceChange(TranscriberActionPanelListStartKey.self) { start in
                    let scrolled = start < -TranscriberListMetrics.actionPanelHairline
                    if scrolled != isScrolled { isScrolled = scrolled }
                }
                .onPreferenceChange(TranscriberActionPanelRowEdgesKey.self) { rows in
                    guard !TranscriberActionPanelLogic.drawsLazily(drawnSections),
                          rows.map(\.id) != measuredEdges.map(\.id) else { return }
                    measuredEdges = rows.map { row in
                        TranscriberActionPanelRowEdge(id: row.id, maxY: row.maxY / m.rem(1),
                                                      minY: row.minY.map { $0 / m.rem(1) })
                    }
                }
                .frame(maxHeight: m.rem(viewport))
                .fixedSize(horizontal: false, vertical: true)
                // At rest the list ends on a whole row under the fade, which says that rows remain. Once
                // it moves, both edges can cut one.
                .overlay(alignment: .top) {
                    if isScrolled { TranscriberActionPanelFade(edge: .top) }
                }
                .overlay(alignment: .bottom) {
                    if fit.continues, !showsListEnd {
                        TranscriberActionPanelFade(edge: .bottom)
                    }
                }
                .onAppear {
                    // A list can open on a row far down, such as the chosen language. The change
                    // below does not fire for that first value, which is set before the view exists.
                    // It opens with a row's top edge at its own, never on half a row. Two columns
                    // have no single row order, so only their page scrolls.
                    if columnSections == nil {
                        if let first = TranscriberActionPanelLogic.openingRowID(
                            selectedID, in: drawnSections, spans: rowSpans, rowsHeight: fit.rowsHeight) {
                            proxy.scrollTo(first, anchor: .top)
                        }
                    } else if pageTitle != nil, let selectedID {
                        proxy.scrollTo(selectedID, anchor: TranscriberActionPanelLogic.selectedRowScrollAnchor)
                    }
                }
                .onChange(of: showsListEnd) { _, ends in
                    // Rows of two heights can make the view of the end shorter than the rows at
                    // rest. The scroll view stops short of it on its own, so it is taken there.
                    if ends, viewport < fit.rowsHeight { proxy.scrollTo(Self.listContentID, anchor: .bottom) }
                }
                .onChange(of: selectedID) { _, id in
                    guard let id else { return }
                    proxy.scrollTo(id, anchor: TranscriberActionPanelLogic.selectedRowScrollAnchor)
                }
            }
            if fit.continues, !showsListEnd {
                TranscriberActionPanelMore()
            }
            if let preview {
                TranscriberActionPanelPreview(title: preview.title, text: preview.text)
            }
            if let footerActions {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
                footerActions
                    .frame(maxWidth: .infinity, minHeight: m.rem(TranscriberListMetrics.actionPanelFooterHeight), alignment: .leading)
            } else if let footer {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
                Text(keyHint(footer))
                    .font(m.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.horizontal, m.spacing10)
                    .frame(maxWidth: .infinity, minHeight: m.rem(TranscriberListMetrics.actionPanelFooterHeight), alignment: .leading)
            }
        }
        .frame(width: m.rem(width))
        .background(drawsSurface ? AnyShapeStyle(TranscriberTheme.backgroundRaised) : AnyShapeStyle(Color.clear),
                    in: RoundedRectangle(cornerRadius: m.cornerPanel))
        .overlay {
            if drawsSurface {
                RoundedRectangle(cornerRadius: m.cornerPanel)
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
                    .padding(.top, m.hairline)
                    .padding(.horizontal, m.spacing12)
                    .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: m.cornerPanel))
        .transcriberElevation(drawsSurface ? .overlay : nil)
        .onAppear { queryFocused = showsFilterField && focusesFilterField }
        .task {
            // While VoiceOver or another reader follows the window, the first request of a panel
            // that opens again goes nowhere, and typing would miss the field. Ask until it has it.
            // A field somebody went to in the meantime keeps the keyboard.
            guard showsFilterField, focusesFilterField else { return }
            let editorAtOpening = NSApp.keyWindow?.firstResponder as? NSText
            for _ in 0..<5 {
                try? await Task.sleep(for: .milliseconds(30))
                guard !Task.isCancelled, !queryFocused else { return }
                if let editor = NSApp.keyWindow?.firstResponder as? NSText, editor !== editorAtOpening { return }
                queryFocused = true
            }
        }
        .onChange(of: showsFilterField) { _, show in
            if show { queryFocused = true }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(pageTitle.map { "Back to \($0)" } ?? "Actions")
    }
}

private extension View {
    /// Reports where this row stands in its list.
    func measuresActionPanelRow(_ id: String) -> some View {
        background {
            GeometryReader { row in
                let frame = row.frame(in: .named(TranscriberActionPanelRowEdgesKey.space))
                Color.clear.preference(
                    key: TranscriberActionPanelRowEdgesKey.self,
                    value: [TranscriberActionPanelRowEdge(id: id, maxY: frame.maxY, minY: frame.minY)])
            }
        }
    }

    /// Makes this the space its rows are measured in, and reports where it starts and ends
    /// against its scroll view.
    func measuresActionPanelList() -> some View {
        coordinateSpace(name: TranscriberActionPanelRowEdgesKey.space)
            .background {
                GeometryReader { content in
                    let frame = content.frame(in: .named(TranscriberActionPanelListEndKey.space))
                    Color.clear
                        .preference(key: TranscriberActionPanelListEndKey.self, value: frame.maxY)
                        .preference(key: TranscriberActionPanelListStartKey.self, value: frame.minY)
                }
            }
    }
}

/// The top row of a page inside the Menu panel: a back chevron and the page title.
struct TranscriberActionPanelBackRow: View {
    let title: String
    let onBack: () -> Void
    @State private var isHovering = false
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        Button(action: onBack) {
            HStack(spacing: m.spacing6) {
                TranscriberIcon(.caretLeft, size: m.glyphMicro)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(m.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, m.spacing10)
            .frame(maxWidth: .infinity, minHeight: m.rem(TranscriberListMetrics.actionPanelBackRowHeight), alignment: .leading)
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
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var effectiveMark: TranscriberActionMark {
        TranscriberActionPanelLogic.mark(of: action)
    }

    private var highlightTerms: [String] {
        if !action.highlightTerms.isEmpty { return action.highlightTerms }
        return action.highlightsQuery ? TranscriberSearchHighlightLogic.terms(in: highlightQuery) : []
    }

    /// The words in the font of their line. Only the runs that match a search differ.
    private func styledText(_ text: String, font: Font) -> Text {
        let terms = highlightTerms
        guard !terms.isEmpty else { return Text(text).font(font) }
        return Text(TranscriberSearchHighlightLogic.attributed(text, terms: terms, font: font)).font(font)
    }

    var body: some View {
        let ink = TranscriberActionPanelLogic.ink(of: action, resting: TranscriberTheme.textPrimary)
        let iconInk = TranscriberActionPanelLogic.ink(of: action, resting: TranscriberTheme.textSecondary)
        return Button(action: onRun) {
            // A one-line row competes with its key cap as a whole. A described row only does so
            // on its title line, since its description wraps under it.
            keyCapFitting(when: action.subtitle == nil, line(ink: ink, iconInk: iconInk))
            .padding(.horizontal, m.spacing10)
            .padding(.vertical, action.subtitle == nil ? 0 : m.spacing6)
            .frame(maxWidth: .infinity,
                   minHeight: m.rem(action.subtitle == nil ? TranscriberListMetrics.actionPanelRowHeight : TranscriberListMetrics.actionPanelTwoLineRowHeight),
                   alignment: .leading)
            .background(TranscriberSelectionPlate(isSelected: isSelected, radius: m.cornerSmall))
            .contentShape(Rectangle())
        }
        // The system's plain style dims a disabled label once more, under the ink the row already
        // takes, so the row wears the press style that draws nothing.
        .transcriberTriggerPress()
        .disabled(!action.isEnabled)
        .onHover { hovering in
            if hovering { onHover?() }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .transcriberChosenValue(effectiveMark == .on)
        .accessibilityHint(action.badges.map(\.text).joined(separator: ", "))
        .chatAccessibilityIdentifier(action.identifier)
    }

    /// The row's content. A described row with a step stands the step after both lines, centred
    /// on them, so its height never pushes the title and the description apart.
    @ViewBuilder
    private func line(ink: Color, iconInk: Color) -> some View {
        if TranscriberActionPanelLogic.stepStandsBesideText(action) {
            HStack(alignment: .center, spacing: m.spacing10) {
                leadAndText(ink: ink, iconInk: iconInk)
                valueLabel
            }
        } else {
            leadAndText(ink: ink, iconInk: iconInk)
        }
    }

    /// The mark column, icon, title, description and what trails them.
    private func leadAndText(ink: Color, iconInk: Color) -> some View {
        let symbolIsMark = TranscriberActionPanelLogic.drawsSymbolInMarkColumn(action, showsMarkColumn: showsMarkColumn)
        return HStack(alignment: action.subtitle == nil ? .center : .top, spacing: m.spacing10) {
            if showsMarkColumn {
                Group {
                    if symbolIsMark {
                        TranscriberStoredIcon(symbol: action.symbol, size: m.glyphMicro)
                            .foregroundStyle(iconInk)
                            .accessibilityHidden(true)
                    } else {
                        markView
                    }
                }
                    .frame(width: m.rem(TranscriberActionPanelMetrics.markColumnWidth))
                    .padding(.trailing, -m.spacing4)
                    .padding(.top, action.subtitle == nil ? 0 : m.spacing6)
            }
            // The mark column carries the choice, so a chosen row keeps its own icon.
            if let person = action.avatarName {
                // Wider than the icon slot on both sides, so the titles stay in one line with
                // the rows that carry an icon.
                TranscriberAvatar(name: person, size: TranscriberListMetrics.actionPanelAvatarSize,
                                  fontSize: TranscriberListMetrics.actionPanelAvatarFontSize)
                    .opacity(action.isEnabled ? 1 : TranscriberTheme.disabledGraphic)
                    .frame(width: m.rem(TranscriberActionPanelMetrics.iconColumnWidth))
            } else if !action.symbol.isEmpty, !symbolIsMark {
                TranscriberStoredIcon(symbol: action.symbol, size: m.glyphSmall)
                    .foregroundStyle(iconInk)
                    .frame(width: m.rem(TranscriberActionPanelMetrics.iconColumnWidth))
                    .padding(.top, action.subtitle == nil ? 0 : m.spacing2)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: m.spacing2) {
                keyCapFitting(when: action.subtitle != nil, titleLine(ink: ink))
                if let subtitle = action.subtitle {
                    styledText(subtitle, font: m.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(2)
                        .truncationMode(.tail)
                }
            }
            // The name is asked for its width first, and the badges take what it leaves.
            .layoutPriority(action.subtitle == nil ? 1 : 0)
            if action.subtitle == nil {
                // The spacer stands in a stack without gaps, so the empty room has no width and no
                // second gap. Either one costs a row its key cap while the name has room.
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    HStack(spacing: m.spacing10) {
                        fittingBadges
                        valueLabel
                        accessory
                    }
                }
            }
        }
    }

    /// The title, and on a described row its badges, value and key cap beside it. A step is
    /// the exception and stands beside both lines.
    private func titleLine(ink: Color) -> some View {
        HStack(spacing: m.spacing10) {
            styledText(action.title, font: m.calloutMedium())
                .foregroundStyle(ink)
                .lineLimit(1)
                .truncationMode(.tail)
                .layoutPriority(2)
                // A name cut to an ellipsis keeps its whole text on hover.
                .help(action.title)
            if action.subtitle != nil {
                ForEach(action.badges, id: \.self) { badge in
                    TranscriberBadge(text: badge.text, tone: .neutral, symbol: badge.symbol, neutralInk: TranscriberTheme.textSecondary)
                        .fixedSize()
                }
                Spacer(minLength: 0)
                if !TranscriberActionPanelLogic.stepStandsBesideText(action) {
                    valueLabel
                }
                accessory
            }
        }
    }

    /// Draws `row` whole where it fits. A tighter row drops its key cap and lets its value give
    /// way, so the word and the caret stay whole, and only then is the word cut. The key still
    /// runs the row.
    @ViewBuilder
    private func keyCapFitting<Row: View>(when fits: Bool, _ row: Row) -> some View {
        let hasKeyCap = isSelected ? showsReturnHint : action.shortcut != nil
        if fits, hasKeyCap || action.valueText?.isEmpty == false {
            ViewThatFits(in: .horizontal) {
                row
                row.environment(\.transcriberActionRowIsTight, true)
            }
        } else {
            row
        }
    }

    /// The trailing key, return key or chevron. A described row keeps it on the title line, so
    /// the description keeps the row's full width and moving the highlight never cuts it shorter.
    @ViewBuilder
    private var accessory: some View {
        HStack(spacing: m.spacing4) {
            // Return runs the highlighted row, so it shows the return key, as Raycast does.
            if isSelected, showsReturnHint {
                TranscriberActionRowKeyCap(shortcut: .returnKey)
            } else if !isSelected, let shortcut = action.shortcut {
                TranscriberActionRowKeyCap(shortcut: shortcut)
            }
            // A row with a settings page keeps its disclosure chevron even while focused.
            if action.children != nil || action.detail != nil {
                TranscriberIcon(.caretRight, size: m.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
    }

    /// The badges of a row without a description line: all of them, else the first, such as
    /// Default, else none. A name is never cut to keep a badge.
    @ViewBuilder
    private var fittingBadges: some View {
        if !action.badges.isEmpty {
            ViewThatFits(in: .horizontal) {
                badgeRow(action.badges)
                badgeRow(Array(action.badges.prefix(1)))
                Color.clear.frame(width: 0, height: 0)
            }
        }
    }

    private func badgeRow(_ badges: [TranscriberActionBadge]) -> some View {
        HStack(spacing: m.spacing10) {
            ForEach(badges, id: \.self) { badge in
                TranscriberBadge(text: badge.text, tone: .neutral, symbol: badge.symbol, neutralInk: TranscriberTheme.textSecondary)
                    .fixedSize()
            }
        }
    }

    /// The row's current value, such as the chosen model, quieter than the title.
    @ViewBuilder
    private var valueLabel: some View {
        if let valueText = action.valueText, !valueText.isEmpty {
            if action.valueIsStep {
                // A step the whole row runs, such as Download, wears the outlined regular button,
                // so it never reads as a bare word beside a badged row. It takes its own width,
                // so the title gives way first and the word is never cut.
                TranscriberButtonLabel(valueText, size: .regular)
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .frame(minHeight: m.rem(TranscriberControlSize.regular.height))
                    .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: m.cornerSmall))
                    .overlay {
                        RoundedRectangle(cornerRadius: m.cornerSmall)
                            .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                    }
                    .fixedSize()
                    .accessibilityHidden(true)
            } else {
                Text(valueText)
                    .font(m.callout())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .modifier(TranscriberActionRowValueWidth(isShort: TranscriberActionPanelLogic.keepsValueWhole(valueText)))
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private var markView: some View {
        switch effectiveMark {
        case .on:
            TranscriberIcon(.check, size: m.glyphMicro)
                .foregroundStyle(TranscriberTheme.accentText)
                .accessibilityHidden(true)
        case .mixed:
            RoundedRectangle(cornerRadius: m.cornerMicro)
                .fill(TranscriberTheme.accentText)
                .frame(width: m.rem(TranscriberActionPanelMetrics.mixedMarkWidth),
                       height: m.rem(TranscriberActionPanelMetrics.mixedMarkHeight))
                .accessibilityHidden(true)
        case .off, .none:
            Color.clear
                .frame(width: m.glyphMicro, height: m.glyphMicro)
                .accessibilityHidden(true)
        }
    }
}

/// Set on the variant of a row that has no room for everything it carries.
private struct TranscriberActionRowTightKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    var transcriberActionRowIsTight: Bool {
        get { self[TranscriberActionRowTightKey.self] }
        set { self[TranscriberActionRowTightKey.self] = newValue }
    }
}

/// The key cap of a row, which leaves a tight row before the row's word is cut.
private struct TranscriberActionRowKeyCap: View {
    let shortcut: TranscriberShortcut
    @Environment(\.transcriberActionRowIsTight) private var isTight

    var body: some View {
        if !isTight {
            TranscriberShortcutHint(shortcut: shortcut)
        }
    }
}

/// A short value, such as a day, stays whole in every row and the title shortens at its end, with
/// the whole title in its help. A long value stays in a tight row only as far as the title leaves room.
private struct TranscriberActionRowValueWidth: ViewModifier {
    let isShort: Bool
    @Environment(\.transcriberActionRowIsTight) private var isTight

    func body(content: Content) -> some View {
        content
            .layoutPriority(isShort || !isTight ? 1 : 0)
            .fixedSize(horizontal: isShort, vertical: false)
    }
}

/// The empty part: one line in place of the rows when nothing matches the filter. Every list
/// that draws Menu panel rows uses it, so an empty search reads the same in each.
struct TranscriberActionPanelEmpty: View {
    static let defaultMessage = "No matching actions"
    var message: String = defaultMessage
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        Text(message)
            .font(m.callout())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .padding(m.spacing10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("actionPanel.empty")
    }
}

/// Where the end of the list sits against its viewport, so the More below line knows when the
/// last row is in view.
private struct TranscriberActionPanelListEndKey: PreferenceKey {
    static let space = "actionPanel.list"
    static let defaultValue: CGFloat = .greatestFiniteMagnitude
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = min(value, nextValue()) }
}

/// Where the top of the list sits against its viewport, so a scrolled list fades its cut edges.
private struct TranscriberActionPanelListStartKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = min(value, nextValue()) }
}

/// The fade into the panel fill at an edge that cuts a scrolled list.
private struct TranscriberActionPanelFade: View {
    let edge: VerticalEdge
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        LinearGradient(colors: [TranscriberTheme.backgroundRaised, TranscriberTheme.backgroundRaised.opacity(0)],
                       startPoint: edge == .top ? .top : .bottom,
                       endPoint: edge == .top ? .bottom : .top)
            .frame(height: m.rem(TranscriberListMetrics.actionPanelFadeHeight))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The drawn bottom edge of every row, measured in the list's own space, so scrolling never moves it.
private struct TranscriberActionPanelRowEdgesKey: PreferenceKey {
    static let space = "actionPanel.rows"
    static var defaultValue: [TranscriberActionPanelRowEdge] { [] }
    static func reduce(value: inout [TranscriberActionPanelRowEdge], nextValue: () -> [TranscriberActionPanelRowEdge]) {
        value += nextValue()
    }
}

/// The line under a list that is longer than its panel. It goes once the last row is in view, and
/// the list takes as much of its place as holds whole rows. A list that a panel cuts at its top
/// says so with the same line over it.
struct TranscriberActionPanelMore: View {
    var edge: VerticalEdge = .bottom
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        HStack(spacing: m.spacing4) {
            Text(edge == .top ? "More above" : "More below")
                .font(m.metadata())
            TranscriberIcon(edge == .top ? .caretUp : .caretDown, size: m.glyphSmall)
        }
        .foregroundStyle(TranscriberTheme.textTertiary)
        .frame(maxWidth: .infinity)
        .frame(height: m.rem(TranscriberListMetrics.actionPanelMoreHeight))
        // The hairline stands between the line and the list.
        .overlay(alignment: edge == .top ? .bottom : .top) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
        }
        .allowsHitTesting(false)
        // VoiceOver reads every row of the list, so the cue would only repeat what it finds.
        .accessibilityHidden(true)
    }
}

/// A Menu panel group title, with an optional quieter note after it that says what the group is.
struct TranscriberActionSectionHeader: View {
    let title: String
    var note: String? = nil
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: m.spacing8) {
            // A title with a note reads one step brighter so the two words stay apart. A plain
            // title keeps the Menu panel's quiet header ink.
            Text(title)
                .font(m.metadata())
                .foregroundStyle(note == nil ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary)
            if let note {
                Text(note)
                    .font(m.metadataRegular())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
        }
        .lineLimit(1)
        .truncationMode(.tail)
        .padding(.horizontal, m.spacing10)
        .padding(.top, m.spacing6)
        .padding(.bottom, m.spacing3)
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
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        HStack(alignment: .top, spacing: m.spacing10) {
            (Text(notice.title).foregroundStyle(TranscriberTheme.textPrimary).fontWeight(.semibold)
                + Text(" " + notice.message).foregroundStyle(TranscriberTheme.textSecondary))
                .font(m.caption())
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onDismiss) {
                TranscriberIcon(.x, size: m.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: m.rem(TranscriberActionPanelMetrics.dismissBoxSide),
                           height: m.rem(TranscriberActionPanelMetrics.dismissBoxSide))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Dismiss tip")
            .accessibilityLabel("Dismiss tip")
        }
        .padding(m.spacing10)
        .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: m.cornerMedium))
        .padding(.horizontal, m.rem(TranscriberListMetrics.actionPanelPadding) + m.spacing2)
        .padding(.top, m.rem(TranscriberListMetrics.actionPanelPadding) + m.spacing2)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("actionPanel.notice")
    }
}

/// The preview part under the list: what the highlighted row reads and what it inserts, so the
/// list rows stay one line of description each.
struct TranscriberActionPanelPreview: View {
    let title: String
    let text: String
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
            Text(text)
                .font(m.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, m.spacing14)
                .padding(.vertical, m.spacing10)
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

private struct TranscriberActionPanelRoomKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

private struct TranscriberActionPanelLimitKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

private struct TranscriberActionPanelKeptClearKey: EnvironmentKey {
    static let defaultValue: CGRect? = nil
}

extension EnvironmentValues {
    /// The room of the surface a Command-K panel hangs over, in unzoomed points, or nil where
    /// nothing measured it.
    var transcriberActionPanelRoom: CGFloat? {
        get { self[TranscriberActionPanelRoomKey.self] }
        set { self[TranscriberActionPanelRoomKey.self] = newValue }
    }

    /// A bar the Command-K panel of an in-page host must not cover, in the window's coordinates,
    /// as `.global` reports it. The panel starts under it and takes what is left of the surface.
    /// A screen sets it on its panel layer while the bar holds a control that has to stay in sight.
    var transcriberActionPanelKeptClear: CGRect? {
        get { self[TranscriberActionPanelKeptClearKey.self] }
        set { self[TranscriberActionPanelKeptClearKey.self] = newValue }
    }

    /// The height a panel drawn inside the window may not pass, in unzoomed points. Only the inset
    /// of an in-page panel sets it: a floating panel may reach past its window.
    fileprivate var transcriberActionPanelLimit: CGFloat? {
        get { self[TranscriberActionPanelLimitKey.self] }
        set { self[TranscriberActionPanelLimitKey.self] = newValue }
    }
}

/// Insets a Command-K panel beside its bar and tells it how much room its surface has, so a
/// screen that places its own panel needs no arithmetic for the list to grow.
private struct TranscriberActionPanelInsetModifier: ViewModifier {
    let placement: TranscriberActionBarPlacement
    var trailingInset: CGFloat? = nil
    @State private var surface: CGRect = .zero
    @Environment(\.transcriberActionPanelKeptClear) private var keptClear
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    func body(content: Content) -> some View {
        let covered = TranscriberActionPanelLogic.covered(by: keptClear, surface: surface)
        let room = surface.height > 0
            ? TranscriberActionPanelLogic.room(surfaceHeight: surface.height, covered: covered, metrics: m) : nil
        return content
            .environment(\.transcriberActionPanelRoom, room)
            .environment(\.transcriberActionPanelLimit, room)
            .padding(.trailing, trailingInset ?? m.spacing8)
            .padding(.top, placement.isHeader ? covered + m.spacing6 : 0)
            .padding(.bottom, placement.isHeader ? 0 : m.spacing6)
            // The frame takes the surface's height whatever the panel needs, and adds no hit area,
            // so a click beside the panel still reaches the layer that closes it.
            .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: placement.panelAlignment)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { surface = $0 }
    }
}

extension View {
    /// The panel's inset from the screen edges beside the bar that opened it. Put it on the
    /// panel inside the layer that covers the surface, which the list then grows into.
    func transcriberActionPanelInset(_ placement: TranscriberActionBarPlacement = .header,
                                     trailingInset: CGFloat? = nil) -> some View {
        modifier(TranscriberActionPanelInsetModifier(placement: placement, trailingInset: trailingInset))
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
    /// The most height the panel may take in unzoomed points, or nil for the shared list cap.
    var maximumHeight: CGFloat? = nil
    /// The most width the panel may take in unzoomed points, or nil for the shared width. A host
    /// that must keep the panel inside a narrow window passes its cap, and the overlay then also
    /// holds the panel 16 u inside the visible width it measures, so no word or key cap is cut
    /// at the window edge.
    var maximumWidth: CGFloat? = nil
    /// The distance the panel's trailing edge keeps from the surface's trailing edge, in drawn
    /// points, or nil for the shared inset. A page whose content stands inside a grid gutter
    /// passes that gutter, so the panel ends on the content's right line and not on the window's.
    var trailingInset: CGFloat? = nil
    /// The rows before the typed filter, so the panel keeps its mark column while one is typed.
    var listedSections: [TranscriberActionSection]? = nil
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in a menu of a floating surface, the main window zoom elsewhere.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        // The reader says how much room the surface under the bar has for the list.
        GeometryReader { surface in
            // The visible width less 16 u on each side caps the panel, so a narrow window cuts
            // no word or key cap at the window edge.
            let width = TranscriberActionPanelLogic.cappedWidth(maximum: maximumWidth,
                                                                visibleWidth: surface.size.width, metrics: m)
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
                    width: width,
                    maximumHeight: maximumHeight,
                    roomCap: TranscriberActionPanelLogic.room(surfaceHeight: surface.size.height),
                    listedSections: listedSections,
                    onRun: onRun
                )
                .transcriberActionPanelInset(placement, trailingInset: trailingInset)
            }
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
            // The one name of the skill, as the skill enum and the selection bar read it. No key
            // cap: no command of the app owns Option-Command-I, so the cap would advertise a key
            // that runs nothing outside this open menu.
            TranscriberAction(id: improveID, title: "Improve writing", symbol: "sparkle",
                         isEnabled: canImprove) { perform(improveID) },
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
            TranscriberAction(id: "slash-text", title: "Text", symbol: NotesToolbarBlockType.text.symbol ?? "") { perform("slash-text") },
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
