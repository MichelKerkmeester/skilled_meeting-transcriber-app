// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Table Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import MuesliCore
@testable import MuesliNativeApp

@Suite("Dictionary table")
struct DictionaryTableTests {
    private static let base = Date(timeIntervalSince1970: 1_800_000_000)

    private static func id(_ index: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index))!
    }

    private let words: [CustomWord] = [
        CustomWord(id: id(1), word: "Zorvane", replacement: nil, addedAt: base, tags: ["Clients"]),
        CustomWord(id: id(2), word: "quillet", replacement: "Quillet", matchingThreshold: 0.92,
                   addedAt: base.addingTimeInterval(10), tags: ["Product", "Clients"]),
        CustomWord(id: id(3), word: "brenix labs", replacement: "Brennix Labs", addedAt: base.addingTimeInterval(20)),
        CustomWord(id: id(4), word: "Telodo", replacement: nil, matchingThreshold: 0.78,
                   addedAt: base.addingTimeInterval(30), tags: ["Team"]),
        CustomWord(id: id(5), word: "fenkaru", replacement: "Fen-Karu", addedAt: nil, tags: ["Product"]),
    ]

    private func sorted(_ key: DictionarySortKey, ascending: Bool) -> [String] {
        DictionaryBrowser.sorted(words, by: DictionarySort(key: key, ascending: ascending)).map(\.word)
    }

    // MARK: - Sorting

    @Test("Every column sorts, and a word without the value goes last in either direction")
    func everyColumnSorts() {
        #expect(sorted(.replacement, ascending: true) == ["brenix labs", "fenkaru", "quillet", "Zorvane", "Telodo"])
        #expect(sorted(.replacement, ascending: false) == ["quillet", "fenkaru", "brenix labs", "Zorvane", "Telodo"])
        #expect(sorted(.tags, ascending: true) == ["Zorvane", "quillet", "fenkaru", "Telodo", "brenix labs"])
        #expect(sorted(.tags, ascending: false) == ["Telodo", "quillet", "fenkaru", "Zorvane", "brenix labs"])
        #expect(sorted(.threshold, ascending: false) == ["quillet", "Zorvane", "brenix labs", "fenkaru", "Telodo"])
        #expect(sorted(.threshold, ascending: true) == ["Telodo", "Zorvane", "brenix labs", "fenkaru", "quillet"])
    }

    @Test("Heard as and Added keep the sorts the list had before every column could sort")
    func legacySortsStay() {
        #expect(sorted(.word, ascending: true) == ["brenix labs", "fenkaru", "quillet", "Telodo", "Zorvane"])
        #expect(DictionarySort.alphabetical == DictionarySort(key: .word, ascending: true))
        // An undated word counts as the oldest, as it always has.
        #expect(sorted(.addedAt, ascending: true) == ["fenkaru", "Zorvane", "quillet", "brenix labs", "Telodo"])
        #expect(sorted(.addedAt, ascending: false) == ["Telodo", "brenix labs", "quillet", "Zorvane", "fenkaru"])
        #expect(DictionaryQuery().sort == .newest)
    }

    @Test("A header click sorts by its column in the column's own first direction, and again reverses")
    func headerClicks() {
        let byMatch = DictionarySort.newest.clicked(.threshold)
        #expect(byMatch == DictionarySort(key: .threshold, ascending: false))
        #expect(byMatch.clicked(.threshold) == DictionarySort(key: .threshold, ascending: true))
        #expect(byMatch.clicked(.word) == .alphabetical)
        #expect(DictionarySort.alphabetical.clicked(.word) == .reverseAlphabetical)
        #expect(DictionarySort(key: .tags).title == "Tags, A to Z")
        #expect(DictionarySort(key: .threshold).title == "Match, High to low")
        // The table's columns and the core sort agree on each column's first direction.
        for column in DictionaryTable.columns {
            #expect(column.defaultAscending == column.key.defaultAscending, "\(column.title)")
            #expect(column.title == column.key.title)
            let click = MuesliInlineTableLayout.headerClick(column, activeKey: .addedAt, ascending: false)
            if column.key != .addedAt {
                #expect(DictionarySort(key: click.key, ascending: click.ascending) == DictionarySort.newest.clicked(column.key))
            }
        }
    }

    // MARK: - Inline edit

    @Test("Saving a Heard as or Write as cell keeps the word's id, date, threshold and tags")
    func savingACellKeepsTheRest() {
        let word = words[1]
        let renamed = DictionaryTable.applying("quillets", to: .word, of: word)
        #expect(renamed?.id == word.id && renamed?.word == "quillets" && renamed?.replacement == "Quillet")
        #expect(renamed?.addedAt == word.addedAt && renamed?.tags == word.tags && renamed?.matchingThreshold == 0.92)
        let cleared = DictionaryTable.applying("", to: .replacement, of: word)
        #expect(cleared?.replacement == nil && cleared?.word == "quillet")
        #expect(DictionaryTable.applying("quillet", to: .word, of: word) == nil)
        #expect(DictionaryTable.applying("  ", to: .word, of: word) == nil)
        #expect(DictionaryTable.applying("x", to: .tags, of: word) == nil)
    }

    @Test("A cell edit commits on Return and reverts on Escape, through the stored text")
    func commitAndRevert() {
        let word = words[2]
        let cell = DictionaryCell(row: word.id, column: .replacement)
        var edit = MuesliInlineEdit(cell: cell, original: DictionaryTable.text(of: .replacement, in: word))
        edit.text = "Brennix Labs Inc"
        guard case .save(let value) = edit.commit(allowsEmpty: true) else {
            Issue.record("A changed cell should save")
            return
        }
        #expect(DictionaryTable.applying(value, to: .replacement, of: word)?.replacement == "Brennix Labs Inc")
        #expect(edit.escape == .revert)
        let reverted = edit.reverted()
        #expect(reverted.text == "Brennix Labs" && reverted.commit(allowsEmpty: true) == .unchanged)
        var emptied = MuesliInlineEdit(cell: DictionaryCell(row: word.id, column: .word), original: word.word)
        emptied.text = ""
        #expect(emptied.commit(allowsEmpty: false) == .refuse)
        #expect(DictionaryTable.text(of: .replacement, in: words[0]).isEmpty)
    }

    @Test("The arrows step a focused Match cell one point at a time inside the allowed range")
    func thresholdSteps() {
        #expect(DictionaryTable.stepped(0.85, by: 1) == 0.86)
        #expect(DictionaryTable.stepped(0.85, by: -3) == 0.82)
        #expect(DictionaryTable.stepped(0.95, by: 1) == CustomWord.thresholdRange.upperBound)
        #expect(DictionaryTable.stepped(0.70, by: -1) == CustomWord.thresholdRange.lowerBound)
        #expect(DictionaryTable.applying(threshold: 0.92, to: words[1]) == nil)
        let stricter = DictionaryTable.applying(threshold: 0.93, to: words[1])
        #expect(stricter?.matchingThreshold == 0.93 && stricter?.id == words[1].id && stricter?.tags == words[1].tags)
        #expect(DictionaryTable.meterProgress(CustomWord.thresholdRange.lowerBound) == 0)
        #expect(DictionaryTable.meterProgress(CustomWord.thresholdRange.upperBound) == 1)
    }

    // MARK: - Columns and keys

    @Test("Tags and then Added give way in a narrow window, and the three editable cells always show")
    func narrowWindowKeepsTheEditableCells() {
        let wide = MuesliInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 900)
        #expect(wide.columns.map(\.key) == [.word, .replacement, .threshold, .tags, .addedAt])
        let middle = MuesliInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 480)
        #expect(middle.columns.map(\.key) == [.word, .replacement, .threshold, .tags])
        let narrow = MuesliInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 340)
        #expect(narrow.columns.map(\.key) == [.word, .replacement, .threshold])
        // At 200 percent zoom the same columns hold at twice the width.
        let zoomed = MuesliInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 680, scale: 2)
        #expect(zoomed.columns.map(\.key) == narrow.columns.map(\.key))
        for key in DictionaryTable.editableColumns {
            #expect(narrow.shows(key))
        }
    }

    @Test("Tab walks Heard as, Write as and Match, then the next word, from the new word row down")
    func tabWalksTheTable() {
        let rows = [DictionaryTable.newRowID, Self.id(1), Self.id(2)]
        let columns = DictionaryTable.editableColumns
        let fromNewWrite = MuesliInlineTableFocus.next(
            from: DictionaryCell(row: DictionaryTable.newRowID, column: .replacement), rows: rows, columns: columns)
        // The new word row has no Match cell, so the page skips the one cell this lands on.
        #expect(fromNewWrite == DictionaryCell(row: DictionaryTable.newRowID, column: .threshold))
        #expect(MuesliInlineTableFocus.next(from: fromNewWrite!, rows: rows, columns: columns)
                == DictionaryCell(row: Self.id(1), column: .word))
        #expect(MuesliInlineTableFocus.next(from: DictionaryCell(row: Self.id(1), column: .threshold), rows: rows, columns: columns)
                == DictionaryCell(row: Self.id(2), column: .word))
        #expect(MuesliInlineTableFocus.next(from: DictionaryCell(row: Self.id(1), column: .word), rows: rows,
                                            columns: columns, backwards: true)
                == DictionaryCell(row: DictionaryTable.newRowID, column: .threshold))
    }

    @Test("With a cell holding the keyboard, Return saves, Escape reverts and the arrows stay with the caret")
    func cellKeys() {
        func outcome(_ command: MuesliListCommand, focused: Bool, marked: Bool = false) -> DictionaryListLogic.Outcome {
            DictionaryListLogic.outcome(for: command, cellFocused: focused, hasMarked: marked, hasQuery: true, hasRows: true)
        }
        #expect(outcome(.activate, focused: true) == .commitCell)
        #expect(outcome(.escape, focused: true) == .escapeCell)
        #expect(outcome(.moveUp, focused: true) == .ignore)
        #expect(outcome(.moveDown, focused: true) == .ignore)
        #expect(outcome(.shortcut(DictionaryShortcuts.actions), focused: true) == .toggleActions)
        #expect(outcome(.shortcut(DictionaryShortcuts.add), focused: true) == .action(DictionaryShortcuts.add))
        #expect(outcome(.shortcut(DictionaryShortcuts.delete), focused: true) == .ignore)
        // With no cell focused, Return puts the caret in the selected word and the arrows move rows.
        #expect(outcome(.activate, focused: false) == .edit)
        #expect(outcome(.moveDown, focused: false) == .moveDown)
        #expect(outcome(.escape, focused: false) == .clearQuery)
        #expect(outcome(.escape, focused: false, marked: true) == .clearMarked)
    }

    @Test("A row reads its date as day, month and year, and nothing for an imported word without one")
    func addedLabels() {
        let utc = TimeZone(identifier: "UTC")!
        let date = Date(timeIntervalSince1970: 1_796_169_600)
        #expect(DictionaryTable.addedLabel(date, locale: Locale(identifier: "en_GB"), timeZone: utc) == "2 Dec 2026")
        #expect(DictionaryTable.addedLabel(nil).isEmpty)
        let label = DictionaryTable.accessibilityLabel(words[3])
        #expect(label.hasPrefix("Telodo, written the same as heard, match 78%, Loose, tags Team"))
        #expect(DictionaryTable.accessibilityLabel(words[4]).contains("written as Fen-Karu"))
        #expect(!DictionaryTable.accessibilityLabel(words[4]).contains("added"))
    }
}

// MARK: - 13. LIBRARY PAGE BEHAVIOR
extension DictionaryTableTests {
    @Test("The create row Match percent aligns with the existing word rows through one spec")
    func createRowPercentAlignsWithWordRows() {
        let columnWidth = rem(DictionaryTable.matchWidth)
        let wordSpec = DictionaryTable.matchSpec(threshold: 0.85, columnWidth: columnWidth)
        let createSpec = DictionaryTable.matchSpec(threshold: 0.85, columnWidth: columnWidth)
        #expect(wordSpec == createSpec)
        #expect(wordSpec.percent == "85%")
        #expect(wordSpec.band == "Default")
        #expect(wordSpec.showsMeter)
        let narrow = DictionaryTable.matchSpec(threshold: 0.85, columnWidth: rem(40))
        #expect(!narrow.showsMeter)
        #expect(narrow.percent == wordSpec.percent && narrow.band == wordSpec.band)
        #expect(DictionaryTable.matchSpec(threshold: 0.85, showsMeter: true) == wordSpec)
    }

    @Test("Bulk selection reserves the check gutter so the first columns never shift")
    func checkGutterReservesColumns() {
        let without = DictionaryTable.selectionGutter(showsMarks: false)
        let with = DictionaryTable.selectionGutter(showsMarks: true)
        #expect(without == with)
        #expect(without > DictionaryBrowserMetrics.selectionWidth)
        let layoutWithout = MuesliInlineTableLayout.layout(DictionaryTable.columns,
                                                           tableWidth: 900 - without, scale: 1,
                                                           measuredWidths: DictionaryTable.measuredWidths(for: words))
        let layoutWith = MuesliInlineTableLayout.layout(DictionaryTable.columns,
                                                        tableWidth: 900 - with, scale: 1,
                                                        measuredWidths: DictionaryTable.measuredWidths(for: words))
        #expect(layoutWithout.columns.map(\.key) == layoutWith.columns.map(\.key))
        #expect(layoutWithout.width(.word) == layoutWith.width(.word))
    }

    @Test("Three or more tags collapse to a count button that opens the full names")
    func tagsCollapseToCountButton() {
        #expect(DictionaryListLogic.tagCell(tags: ["Clients", "Product", "Team"]) == .countButton("3 tags"))
        #expect(DictionaryListLogic.tagCell(tags: ["Clients", "Product"]) == .chips(["Clients", "Product"]))
        #expect(DictionaryListLogic.tagCell(tags: []) == .chips([]))
        #expect(MuesliTagGroupLogic.collapsesToCountTrigger(count: 3))
        #expect(!MuesliTagGroupLogic.collapsesToCountTrigger(count: 2))
        #expect(MuesliTagGroupLogic.countTriggerLabel(1) == "1 tag")
        #expect(MuesliTagGroupLogic.countTriggerLabel(3) == "3 tags")
    }
}
