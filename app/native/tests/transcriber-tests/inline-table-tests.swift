// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Inline Table Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

@Suite("Transcriber inline table")
struct TranscriberInlineTableTests {
    private enum Column: Hashable { case name, note, score, date }

    private static let columns: [TranscriberTableColumn<Column>] = [
        TranscriberTableColumn(key: .name, title: "Name", minWidth: 100),
        TranscriberTableColumn(key: .note, title: "Note", minWidth: 80, dropOrder: 2),
        TranscriberTableColumn(key: .score, title: "Score", minWidth: 60, sortStyle: .number),
        TranscriberTableColumn(key: .date, title: "Date", minWidth: 80, dropOrder: 1, sortStyle: .date),
    ]

    /// The preferred widths a view would measure at 100 percent, all above their floors.
    private static let measured: [Column: CGFloat] = [.name: 160, .note: 100, .score: 70, .date: 90]

    @Test("Sort choices expose the current column and order and preserve an explicit direction")
    @MainActor
    func panelChoices() {
        var selection: Column?
        var ascending = false
        let chip = TranscriberTableSortChip(columns: Self.columns, activeKey: .score, ascending: true) {
            selection = $0
            ascending = $1
        }
        let sections = chip.sections
        #expect(sections.flatMap(\.actions).filter { TranscriberActionPanelLogic.mark(of: $0) == .on }.map(\.title) == ["Score", "Low to high"])
        sections.first?.actions.first { $0.title == "Score" }?.perform()
        #expect(selection == .score && ascending)
        sections.last?.actions.last?.perform()
        #expect(selection == .score && !ascending)
        sections.first?.actions.last?.perform()
        #expect(selection == .date && !ascending)
    }

    @Test("A wide table gives number and date columns their measured width and shares the rest among text columns by need")
    func wideTableSharesSpareByNeed() {
        let layout = TranscriberInlineTableLayout.layout(Self.columns, tableWidth: 600, measuredWidths: Self.measured)
        #expect(layout.columns.map(\.key) == [.name, .note, .score, .date])
        // 600 less two 8 point insets and three 8 point gaps leaves 560. Score and Date keep
        // their measured 70 and 90, leaving 400 shared between Name and Note by need 160 : 100.
        #expect(layout.width(.score) == 70)
        #expect(layout.width(.date) == 90)
        #expect(layout.width(.name) == 246)
        #expect(layout.width(.note) == 153)
    }

    @Test("A narrow table drops columns in their drop order and never drops one without it")
    func narrowTableDropsInOrder() {
        let noDate = TranscriberInlineTableLayout.layout(Self.columns, tableWidth: 300, measuredWidths: Self.measured)
        #expect(noDate.columns.map(\.key) == [.name, .note, .score])
        #expect(!noDate.shows(.date))
        let essentials = TranscriberInlineTableLayout.layout(Self.columns, tableWidth: 200, measuredWidths: Self.measured)
        #expect(essentials.columns.map(\.key) == [.name, .score])
        // Below the minimums the last columns still show, squeezed evenly, so a cell never
        // runs off the page.
        let squeezed = TranscriberInlineTableLayout.layout(Self.columns, tableWidth: 120, measuredWidths: Self.measured)
        #expect(squeezed.columns.map(\.key) == [.name, .score])
        let total = (squeezed.width(.name) ?? 0) + (squeezed.width(.score) ?? 0)
        #expect(total <= 120 - 2 * 8 - 8)
    }

    @Test("Columns give way at the same unzoomed width at every zoom")
    func zoomScalesTheBreakpoints() {
        let doubled = Self.measured.mapValues { $0 * 2 }
        let atDouble = TranscriberInlineTableLayout.layout(Self.columns, tableWidth: 600, scale: 2, measuredWidths: doubled)
        let atNormal = TranscriberInlineTableLayout.layout(Self.columns, tableWidth: 300, scale: 1, measuredWidths: Self.measured)
        #expect(atDouble.columns.map(\.key) == atNormal.columns.map(\.key))
        #expect(atDouble.width(.name) == (atNormal.width(.name) ?? 0) * 2)
        #expect(atDouble.width(.note) == (atNormal.width(.note) ?? 0) * 2)
    }

    @Test("A short-name folder list gives Latest the spare room")
    func shortFolderNamesGiveLatestTheRoom() {
        let measured: [FolderListColumn: CGFloat] = [
            .name: 195, .latest: 230, .lastMeeting: 96, .meetings: 66, .recorded: 68, .people: 52,
        ]
        let layout = TranscriberInlineTableLayout.layout(FolderBrowserLogic.listColumns, tableWidth: 1000,
                                                    measuredWidths: measured)
        #expect(layout.shows(.name) && layout.shows(.latest))
        #expect((layout.width(.latest) ?? 0) > (layout.width(.name) ?? 0))
        #expect((layout.width(.latest) ?? 0) >= 230)
        #expect((layout.width(.name) ?? 0) >= 195)
    }

    @Test("A long-title meeting list keeps Name readable")
    func longTitleMeetingListKeepsNameReadable() {
        let measured: [FolderListColumn: CGFloat] = [
            .name: 520, .latest: 200, .lastMeeting: 96, .meetings: 66, .recorded: 68, .people: 52,
        ]
        let layout = TranscriberInlineTableLayout.layout(FolderBrowserLogic.listColumns, tableWidth: 1000,
                                                    measuredWidths: measured)
        #expect(layout.columns.map(\.key) == FolderListColumn.allCases)
        #expect((layout.width(.name) ?? 0) >= 400)
        #expect((layout.width(.name) ?? 0) > (layout.width(.latest) ?? 0))
        #expect((layout.width(.latest) ?? 0) == 200)
    }

    @Test("Columns never exceed the table width at any width or zoom")
    func columnsNeverExceedTableWidth() {
        for width in [120.0, 300.0, 480.0, 680.0, 900.0, 1225.0] as [CGFloat] {
            for scale in [1.0, 2.0] as [CGFloat] {
                let measured = Self.measured.mapValues { $0 * scale }
                let layout = TranscriberInlineTableLayout.layout(Self.columns, tableWidth: width, scale: scale,
                                                            measuredWidths: measured)
                let total = layout.columns.reduce(0) { $0 + (layout.width($1.key) ?? 0) }
                let fixed = TranscriberInlineTableLayout.fixedWidth(layout.columns, scale: scale)
                #expect(total + fixed <= width + 0.001, "width \(width) scale \(scale)")
            }
        }
    }

    @Test("Drop order holds at narrow widths and at two zoom factors")
    func dropOrderHoldsAtTwoZoomFactors() {
        let atNormal = TranscriberInlineTableLayout.layout(FolderBrowserLogic.listColumns, tableWidth: 560,
                                                      measuredWidths: [.name: 400, .latest: 320, .lastMeeting: 120,
                                                                        .meetings: 70, .recorded: 72, .people: 60])
        let doubled: [FolderListColumn: CGFloat] = [.name: 800, .latest: 640, .lastMeeting: 240,
                                                    .meetings: 140, .recorded: 144, .people: 120]
        let atDouble = TranscriberInlineTableLayout.layout(FolderBrowserLogic.listColumns, tableWidth: 1120, scale: 2,
                                                      measuredWidths: doubled)
        #expect(atNormal.columns.map(\.key) == atDouble.columns.map(\.key))
        #expect(!atNormal.shows(.recorded))
        #expect(atNormal.shows(.name) && atNormal.shows(.latest))
        let total = atNormal.columns.reduce(0) { $0 + (atNormal.width($1.key) ?? 0) }
        #expect(total + TranscriberInlineTableLayout.fixedWidth(atNormal.columns, scale: 1) <= 560)
    }

    @Test("When the need exceeds the room the column most over its fair share gives way first")
    func truncationTakesFromTheWidestFirst() {
        let columns: [TranscriberTableColumn<Column>] = [
            TranscriberTableColumn(key: .name, title: "Name", minWidth: 50),
            TranscriberTableColumn(key: .note, title: "Note", minWidth: 60),
            TranscriberTableColumn(key: .score, title: "Score", minWidth: 60),
        ]
        // 332 less two 8 point insets and two 8 point gaps leaves 300, and the need is 420.
        let layout = TranscriberInlineTableLayout.layout(columns, tableWidth: 332,
                                                    measuredWidths: [.name: 300, .note: 60, .score: 60])
        #expect(layout.width(.name) == 180)
        #expect(layout.width(.note) == 60)
        #expect(layout.width(.score) == 60)
    }

    @Test("A header click sorts by its column; a second click reverses; a new column starts its own way")
    func headerClickSortsAndReverses() {
        let name = Self.columns[0]
        let score = Self.columns[2]
        let date = Self.columns[3]
        let first = TranscriberInlineTableLayout.headerClick(score, activeKey: Column.name, ascending: true)
        #expect(first.key == .score && first.ascending == false)
        let reversed = TranscriberInlineTableLayout.headerClick(score, activeKey: first.key, ascending: first.ascending)
        #expect(reversed.key == .score && reversed.ascending == true)
        let byName = TranscriberInlineTableLayout.headerClick(name, activeKey: Column.date, ascending: false)
        #expect(byName.key == .name && byName.ascending == true)
        #expect(TranscriberInlineTableLayout.headerClick(date, activeKey: Column.name, ascending: true).ascending == false)
        var fixed = name
        fixed.sortStyle = nil
        let unchanged = TranscriberInlineTableLayout.headerClick(fixed, activeKey: Column.score, ascending: false)
        #expect(unchanged.key == .score && unchanged.ascending == false)
    }

    @Test("The sort chip and the header name the column and the direction in words")
    func sortWords() {
        #expect(TranscriberInlineTableLayout.sortChipLabel(columnTitle: "Heard as", style: .text, ascending: true)
                == "Sort: Heard as, A to Z")
        #expect(TranscriberSortDirectionStyle.number.title(ascending: false) == "High to low")
        #expect(TranscriberSortDirectionStyle.date.title(ascending: false) == "Newest first")
        #expect(TranscriberInlineTableLayout.headerAccessibilityValue(isActive: true, style: .text, ascending: false) == "Sorted Z to A")
        #expect(TranscriberInlineTableLayout.headerAccessibilityValue(isActive: false, style: .text, ascending: false).isEmpty)
    }

    @Test("Tab walks the row's editable cells, then the next row; Shift-Tab walks back; the ends leave the table")
    func tabOrder() {
        let rows = ["a", "b"]
        let editable: [Column] = [.name, .note, .score]
        func cell(_ row: String, _ column: Column) -> TranscriberTableCell<String, Column> { TranscriberTableCell(row: row, column: column) }
        #expect(TranscriberInlineTableFocus.next(from: cell("a", .name), rows: rows, columns: editable) == cell("a", .note))
        #expect(TranscriberInlineTableFocus.next(from: cell("a", .score), rows: rows, columns: editable) == cell("b", .name))
        #expect(TranscriberInlineTableFocus.next(from: cell("b", .name), rows: rows, columns: editable, backwards: true) == cell("a", .score))
        #expect(TranscriberInlineTableFocus.next(from: cell("b", .score), rows: rows, columns: editable) == nil)
        #expect(TranscriberInlineTableFocus.next(from: cell("a", .name), rows: rows, columns: editable, backwards: true) == nil)
        // A cell that is not in the walk, or a row that is gone, has no next cell.
        #expect(TranscriberInlineTableFocus.next(from: cell("a", .date), rows: rows, columns: editable) == nil)
        #expect(TranscriberInlineTableFocus.next(from: cell("z", .name), rows: rows, columns: editable) == nil)
        #expect(TranscriberInlineTableFocus.row(after: "a", in: rows, by: 1) == "b")
        #expect(TranscriberInlineTableFocus.row(after: "b", in: rows, by: 1) == "b")
    }

    @Test("Return saves a changed cell, trimmed, and stores nothing for an unchanged one")
    func commitSavesChangedText() {
        var edit = TranscriberInlineEdit(cell: "a", original: "Brennix Labs")
        #expect(edit.commit(allowsEmpty: false) == .unchanged)
        edit.text = "  Brennix Labs  "
        #expect(edit.commit(allowsEmpty: false) == .unchanged)
        edit.text = "Brennix Labs Inc "
        #expect(edit.isChanged)
        #expect(edit.commit(allowsEmpty: false) == .save("Brennix Labs Inc"))
    }

    @Test("A required cell refuses to be emptied; an optional one stores empty as cleared")
    func emptyCells() {
        var required = TranscriberInlineEdit(cell: "word", original: "quillet")
        required.text = "   "
        #expect(required.commit(allowsEmpty: false) == .refuse)
        var optional = TranscriberInlineEdit(cell: "replacement", original: "Quillet")
        optional.text = ""
        #expect(optional.commit(allowsEmpty: true) == .save(""))
        let alreadyEmpty = TranscriberInlineEdit(cell: "replacement", original: "")
        #expect(alreadyEmpty.commit(allowsEmpty: true) == .unchanged)
    }

    @Test("Escape reverts typed text first and leaves the cell on the second press")
    func escapeRevertsThenLeaves() {
        var edit = TranscriberInlineEdit(cell: "a", original: "Telodo", text: "Teledo")
        #expect(edit.escape == .revert)
        edit = edit.reverted()
        #expect(edit.text == "Telodo" && edit.cell == "a")
        #expect(edit.escape == .leave)
        #expect(edit.commit(allowsEmpty: false) == .unchanged)
    }

    @Test("A cell draws nothing at rest, the Slate hairline on a hovered row and the field well with focus")
    func cellChrome() {
        let rest = TranscriberInlineCellState(isFocused: false, isRowHovered: false)
        let hover = TranscriberInlineCellState(isFocused: false, isRowHovered: true)
        let focus = TranscriberInlineCellState(isFocused: true, isRowHovered: true)
        #expect(rest == .rest && rest.fill == nil && rest.edge == nil)
        #expect(hover == .hover && hover.fill == nil && hover.edge == TranscriberTheme.listBorder)
        #expect(focus == .focus && focus.fill == TranscriberTheme.backgroundRaised && focus.edge == nil)
        // The table keeps the Raycast list numbers, so it lines up with every other list.
        #expect(TranscriberInlineTableMetrics.rowHeight == TranscriberListMetrics.rowHeight)
        #expect(TranscriberInlineTableMetrics.headerHeight == 28)
    }

    @Test("A pinned group line names its title and count, and the sort memory of one page never reads another's")
    func pinnedGroupAndSortMemory() throws {
        #expect(TranscriberTablePinnedGroup.title("Needs a name", count: 2) == "Needs a name, 2")
        let suite = "inline-table-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let people = TranscriberTableSortMemory(page: "people", defaults: defaults)
        people.save(DictionarySortKey.addedAt, ascending: false)
        let stored: (key: DictionarySortKey, ascending: Bool) = people.load(fallback: .word, fallbackAscending: true)
        #expect(stored.key == .addedAt && !stored.ascending)
        let other: (key: DictionarySortKey, ascending: Bool) = TranscriberTableSortMemory(page: "dictionary", defaults: defaults)
            .load(fallback: .word, fallbackAscending: true)
        #expect(other.key == .word && other.ascending)
    }

    @Test("rows end before an always visible scroll bar and use the whole width beside an overlay one")
    func rowWidthKeepsScrollBarRoom() {
        let overlay = TranscriberInlineTableLayout.rowWidth(scrollWidth: 800, margins: 12, scrollerStyle: .overlay)
        let legacy = TranscriberInlineTableLayout.rowWidth(scrollWidth: 800, margins: 12, scrollerStyle: .legacy)
        #expect(overlay == 788)
        #expect(legacy == overlay - TranscriberInlineTableLayout.scrollerRoom(scrollerStyle: .legacy))
        #expect(legacy < overlay)
        #expect(TranscriberInlineTableLayout.rowWidth(scrollWidth: 4, margins: 12, scrollerStyle: .overlay) == 0)
    }

    @Test("an open cell draws the shared ring in place of its old edge, and an invalid one keeps its edge")
    func openCellDrawsTheRing() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let table = try String(contentsOf: root.appendingPathComponent(
            "native/sources/native-app/design-system/organisms/editable-table.swift"), encoding: .utf8)
        #expect(table.contains(".transcriberFocusRing(shape, isFocused: isFocused, placement: .inside, showsForPointer: true)"))
        #expect(table.contains("TranscriberFieldStyle.edges(chrome: .boxed, isFocused: false, isInvalid: true)"))
        #expect(TranscriberTableColumn(key: "name", title: "Name").headerInset == 0)
    }
}
