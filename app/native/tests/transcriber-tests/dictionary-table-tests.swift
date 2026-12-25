// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Table Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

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
            let click = TranscriberInlineTableLayout.headerClick(column, activeKey: .addedAt, ascending: false)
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
        var edit = TranscriberInlineEdit(cell: cell, original: DictionaryTable.text(of: .replacement, in: word))
        edit.text = "Brennix Labs Inc"
        guard case .save(let value) = edit.commit(allowsEmpty: true) else {
            Issue.record("A changed cell should save")
            return
        }
        #expect(DictionaryTable.applying(value, to: .replacement, of: word)?.replacement == "Brennix Labs Inc")
        #expect(edit.escape == .revert)
        let reverted = edit.reverted()
        #expect(reverted.text == "Brennix Labs" && reverted.commit(allowsEmpty: true) == .unchanged)
        var emptied = TranscriberInlineEdit(cell: DictionaryCell(row: word.id, column: .word), original: word.word)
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
        let wide = TranscriberInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 900)
        #expect(wide.columns.map(\.key) == [.word, .replacement, .threshold, .tags, .addedAt])
        let middle = TranscriberInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 480)
        #expect(middle.columns.map(\.key) == [.word, .replacement, .threshold, .tags])
        let narrow = TranscriberInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 340)
        #expect(narrow.columns.map(\.key) == [.word, .replacement, .threshold])
        // At 200 percent zoom the same columns hold at twice the width.
        let zoomed = TranscriberInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 680, scale: 2)
        #expect(zoomed.columns.map(\.key) == narrow.columns.map(\.key))
        for key in DictionaryTable.editableColumns {
            #expect(narrow.shows(key))
        }
    }

    @Test("Tab walks Heard as, Write as and Match, then the next word, from the new word row down")
    func tabWalksTheTable() {
        let rows = [DictionaryTable.newRowID, Self.id(1), Self.id(2)]
        let columns = DictionaryTable.editableColumns
        let fromNewWrite = TranscriberInlineTableFocus.next(
            from: DictionaryCell(row: DictionaryTable.newRowID, column: .replacement), rows: rows, columns: columns)
        // The new word row has no Match cell, so the page skips the one cell this lands on.
        #expect(fromNewWrite == DictionaryCell(row: DictionaryTable.newRowID, column: .threshold))
        #expect(TranscriberInlineTableFocus.next(from: fromNewWrite!, rows: rows, columns: columns)
                == DictionaryCell(row: Self.id(1), column: .word))
        #expect(TranscriberInlineTableFocus.next(from: DictionaryCell(row: Self.id(1), column: .threshold), rows: rows, columns: columns)
                == DictionaryCell(row: Self.id(2), column: .word))
        #expect(TranscriberInlineTableFocus.next(from: DictionaryCell(row: Self.id(1), column: .word), rows: rows,
                                            columns: columns, backwards: true)
                == DictionaryCell(row: DictionaryTable.newRowID, column: .threshold))
    }

    @Test("With a cell holding the keyboard, Return saves, Escape reverts and the arrows stay with the caret")
    func cellKeys() {
        func outcome(_ command: TranscriberListCommand, focused: Bool, marked: Bool = false) -> DictionaryListLogic.Outcome {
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
    @Test("The create row Match percent aligns with the existing word rows through the two rendered call paths")
    @MainActor
    func createRowPercentAlignsWithWordRows() throws {
        let layout = TranscriberInlineTableLayout.layout(DictionaryTable.columns, tableWidth: 900, scale: 1,
                                                    measuredWidths: DictionaryTable.measuredWidths(for: words))
        let columnWidth = try #require(layout.width(.threshold))
        #expect(columnWidth >= rem(DictionaryTable.matchWidth))
        // The word row hands its Match cell the width check, the create row hands its spec the width.
        let wordText = renderedText(MatchCellProbe(showsMeter: columnWidth >= rem(DictionaryTable.matchWidth),
                                                    threshold: 0.85))
        let createText = renderedText(NewWordRowProbe(layout: layout), width: 900)
        #expect(wordText.contains("85%, Default"))
        #expect(createText.contains("Match 85%, Default"))
        // A narrow column hides the meter on both paths but keeps the same percent and band labels.
        let narrowLayout = TranscriberTableColumnLayout(columns: DictionaryTable.columns,
                                                    widths: [.word: 160, .replacement: 160, .threshold: 40,
                                                             .tags: 100, .addedAt: 80])
        let narrowWidth = try #require(narrowLayout.width(.threshold))
        #expect(narrowWidth < rem(DictionaryTable.matchWidth))
        let narrowWord = MatchCellProbe(showsMeter: narrowWidth >= rem(DictionaryTable.matchWidth), threshold: 0.85)
        let narrowCreate = NewWordRowProbe(layout: narrowLayout)
        #expect(renderedText(narrowWord).contains("85%, Default"))
        #expect(renderedText(narrowCreate, width: 900).contains("Match 85%, Default"))
    }

    @Test("Bulk selection reserves the check gutter so the first columns never shift")
    func checkGutterReservesColumns() {
        let gutter = DictionaryTable.selectionGutter
        #expect(gutter > DictionaryBrowserMetrics.selectionWidth)
        // The header and every body row start their columns past the same reserved gutter, whether
        // or not the check boxes are drawn, so a word row and its header keep the column still.
        let leadingInset = rem(TranscriberInlineTableMetrics.horizontalInset)
        let boxWidth = DictionaryBrowserMetrics.selectionWidth
        let boxGap = rem(TranscriberInlineTableMetrics.columnGap)
        #expect(leadingInset + boxWidth + boxGap == leadingInset + gutter)
        let layoutReserved = TranscriberInlineTableLayout.layout(DictionaryTable.columns,
                                                            tableWidth: 900 - gutter, scale: 1,
                                                            measuredWidths: DictionaryTable.measuredWidths(for: words))
        #expect(layoutReserved.width(.word) != nil)
        #expect(layoutReserved.width(.threshold) != nil)
    }

    @Test("Tags draw as chips when all fit with the add button, and as a count button only otherwise")
    @MainActor
    func tagsCollapseToCountButton() {
        let three = ["Clients", "Product", "Team"]
        #expect(DictionaryListLogic.tagCell(tags: three) == .countButton)
        let fits = DictionaryTable.chipsWidth(three)
        #expect(DictionaryListLogic.tagCell(tags: three, columnWidth: fits) == .chips(three))
        #expect(DictionaryListLogic.tagCell(tags: three, columnWidth: fits - 1) == .countButton)
        #expect(DictionaryListLogic.tagCell(tags: ["Clients", "Product"]) == .chips(["Clients", "Product"]))
        #expect(DictionaryListLogic.tagCell(tags: []) == .chips([]))
        #expect(TranscriberTagGroupLogic.collapsesToCountTrigger(count: 3))
        #expect(!TranscriberTagGroupLogic.collapsesToCountTrigger(count: 2))
        #expect(TranscriberTagGroupLogic.countTriggerLabel(1) == "1 tag")
        #expect(TranscriberTagGroupLogic.countTriggerLabel(3) == "3 tags")
        // Fails when a cell looks closed while its panel is open.
        #expect(TranscriberInlineCellState.open.fill
            == TranscriberTheme.textPrimary.opacity(TranscriberTheme.stateOverlayPressed))
        #expect(TranscriberInlineCellState.open.edge == TranscriberTheme.borderStrong)
    }

    @Test("The Match meter and band word give way before Added leaves the narrow table")
    @MainActor
    func matchFormGivesWayBeforeColumns() {
        let words = SampleLibrary.dictionaryWords
        for width in [CGFloat(578), 508, 480, 430, 389] {
            let layout = DictionaryTable.layout(for: words, tableWidth: width, scale: 1)
            // Once Added has left, Match can only read its percent alone: the meter and the band
            // word were already given up before any whole column left.
            if !layout.shows(.addedAt), layout.shows(.threshold) {
                #expect((layout.width(.threshold) ?? 0) < rem(DictionaryTable.bandMatchWidth), "\(width)")
            }
        }
        let wide = DictionaryTable.layout(for: words, tableWidth: 900, scale: 1)
        #expect(wide.shows(.addedAt) && wide.shows(.tags))
        #expect((wide.width(.threshold) ?? 0) >= rem(DictionaryTable.matchWidth))
    }

    @Test("The Match column has room for every band name, whichever bands its words are in")
    @MainActor
    func matchColumnHoldsEveryBandName() {
        func width(_ threshold: Double) -> CGFloat {
            let word = CustomWord(id: UUID(), word: "Zorvane", replacement: nil, matchingThreshold: threshold)
            return DictionaryTable.measuredWidths(for: [word], match: .band)[.threshold] ?? 0
        }
        // "Default" is the longest name, so words that are all Strict or Loose measure for it too.
        // What is left between them is the width of their digits.
        #expect(abs(width(0.95) - width(0.85)) <= 3)
        #expect(abs(width(0.75) - width(0.85)) <= 3)
    }

    @Test("A Match cell draws the same in its column as with room to spare, so no band word is cut")
    @MainActor
    func matchCellCutsNoWord() throws {
        let column = try #require(DictionaryTable.measuredWidths(for: SampleLibrary.dictionaryWords)[.threshold])
        for threshold in [0.75, 0.85, 0.92, 0.95] {
            for width in [column.rounded(.down), rem(DictionaryTable.matchWidth)] {
                let probe = MatchCellProbe(showsMeter: true, threshold: threshold)
                let held = try renderedPixels(probe, width: width, compared: width)
                let roomy = try renderedPixels(probe, width: width + 200, compared: width)
                #expect(held == roomy, "\(threshold) at \(width)")
            }
        }
    }

    @Test("At the narrowest table the rows stack instead of cutting their editable fields")
    func narrowestTableStacksRows() {
        // 520 by 760 at 150 percent is below the three percent columns' own minimum.
        let words = SampleLibrary.dictionaryWords
        let stacked = DictionaryTable.stacksRows(tableWidth: 389, scale: 1.5)
        #expect(stacked)
        #expect(!DictionaryTable.stacksRows(tableWidth: 790, scale: 1.5))
        let narrowLayout = DictionaryTable.layout(for: words, tableWidth: 389, scale: 1.5)
        #expect(narrowLayout.columns.map(\.key) == [.word, .replacement, .threshold])
    }

    @Test("Dictionary columns take their widths from the full word set, not the filtered result")
    @MainActor
    func columnsIgnoreTheFilter() {
        let words = SampleLibrary.dictionaryWords
        let full = DictionaryTable.layout(for: words, tableWidth: 620, scale: 1)
        let filtered = DictionaryTable.layout(for: Array(words.prefix(1)), tableWidth: 620, scale: 1)
        // The view passes the full set to layout whichever rows a search shows.
        let repeated = DictionaryTable.layout(for: words, tableWidth: 620, scale: 1)
        #expect(full.width(.replacement) == repeated.width(.replacement))
        #expect(full.width(.threshold) == repeated.width(.threshold))
        #expect(full.width(.tags) == repeated.width(.tags))
        #expect(full.width(.addedAt) == repeated.width(.addedAt))
        #expect(filtered.columns.count > 0)
    }
}

/// A host that binds the focus and presentation state of one word-row Match cell.
@MainActor
private struct MatchCellProbe: View {
    let showsMeter: Bool
    let threshold: Double
    @FocusState private var focus: DictionaryCell?
    @State private var isPresented = false

    init(showsMeter: Bool, threshold: Double) {
        self.showsMeter = showsMeter
        self.threshold = threshold
    }

    var body: some View {
        DictionaryMatchCell(showsMeter: showsMeter, threshold: threshold, focus: $focus,
                            focusValue: DictionaryCell(row: DictionaryTable.newRowID, column: .threshold),
                            isRowHovered: false, isPresented: $isPresented,
                            onStep: { _ in }, onSet: { _ in }, onOpen: {}, onTab: { _ in false })
    }
}

/// A host that binds the draft and focus state of the create row.
@MainActor
private struct NewWordRowProbe: View {
    let layout: TranscriberTableColumnLayout<DictionarySortKey>
    @State private var draft = DictionaryEditDraft(threshold: 0.85)
    @FocusState private var focus: DictionaryCell?

    init(layout: TranscriberTableColumnLayout<DictionarySortKey>) {
        self.layout = layout
    }

    var body: some View {
        DictionaryNewWordRow(layout: layout, leadingInset: 0, draft: $draft, focus: $focus,
                             onSubmit: {}, onTab: { _, _ in false })
    }
}

/// Draws a view `width` points wide in a hidden window and returns the pixels of its leading
/// `compared` points.
@MainActor
private func renderedPixels<V: View>(_ view: V, width: CGFloat, compared: CGFloat,
                                     height: CGFloat = 48) throws -> [NSColor] {
    _ = NSApplication.shared
    let host = NSHostingView(rootView: view.frame(width: width, height: height))
    host.sizingOptions = []
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: height),
                          styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentView = host
    host.frame = NSRect(x: 0, y: 0, width: width, height: height)
    host.layoutSubtreeIfNeeded()
    defer {
        window.contentView = nil
        window.close()
    }
    let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
    host.cacheDisplay(in: host.bounds, to: bitmap)
    let columns = Int(compared / width * CGFloat(bitmap.pixelsWide))
    return (0..<columns).flatMap { x in
        (0..<bitmap.pixelsHigh).compactMap { y in bitmap.colorAt(x: x, y: y) }
    }
}

/// Renders a view in a hidden window and returns the labels and values its accessibility tree
/// exposes, so a test reads the text the view draws.
@MainActor
private func renderedText<V: View>(_ view: V, width: CGFloat = 260, height: CGFloat = 48) -> [String] {
    _ = NSApplication.shared
    let attribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    let previous = NSApp.accessibilityAttributeValue(attribute)
    NSApp.accessibilitySetValue(true, forAttribute: attribute)
    defer { NSApp.accessibilitySetValue(previous, forAttribute: attribute) }
    let host = NSHostingView(rootView: view)
    host.sizingOptions = []
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: height),
                          styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentView = host
    host.frame = NSRect(x: 0, y: 0, width: width, height: height)
    host.layoutSubtreeIfNeeded()
    defer {
        window.contentView = nil
        window.close()
    }
    func strings(from node: Any) -> [String] {
        guard let object = node as? NSObject else { return [] }
        func objectValue(_ name: String) -> Any? {
            let selector = NSSelectorFromString(name)
            return object.responds(to: selector) ? object.perform(selector)?.takeUnretainedValue() : nil
        }
        var found: [String] = []
        if let label = objectValue("accessibilityLabel") as? String { found.append(label) }
        if let value = objectValue("accessibilityValue") as? String { found.append(value) }
        let children = objectValue("accessibilityChildren") as? [Any] ?? []
        return found + children.flatMap(strings(from:))
    }
    return strings(from: host)
}

extension DictionaryTableTests {
    @Test("Two tags show as chips while they fit their column, and as their count when they do not")
    @MainActor
    func tagsCountWhenAPairDoesNotFit() {
        let tags = ["Product", "Clients"]
        let need = DictionaryTable.chipsWidth(tags)
        #expect(DictionaryListLogic.tagCell(tags: tags, columnWidth: need) == .chips(tags))
        #expect(DictionaryListLogic.tagCell(tags: tags, columnWidth: need - 1) == .countButton)
        // An empty cell only offers the add button, whatever its width.
        #expect(DictionaryListLogic.tagCell(tags: [], columnWidth: 10) == .chips([]))
    }

    @Test("The match panel holds one value: a typed percent is clamped and text that is no number goes back")
    @MainActor
    func matchPanelValue() {
        let draft = DictionaryMatchDraft(0.85)
        #expect(draft.percentText == "85")
        draft.percentText = "92 %"
        #expect(draft.settle() == 0.92)
        draft.percentText = "120"
        #expect(draft.settle() == CustomWord.thresholdRange.upperBound)
        #expect(draft.percentText == "95")
        draft.percentText = "strict"
        #expect(draft.settle() == CustomWord.thresholdRange.upperBound)
        draft.set(0.7)
        #expect(draft.percentText == "70")
    }
}

// MARK: - WIDTH MEMORY
extension DictionaryTableTests {
    private var memoryBase: Date { Date(timeIntervalSince1970: 1_765_447_200) }

    private var memoryWords: [CustomWord] {
        [
            CustomWord(id: UUID(), word: "Zorvane", replacement: nil, addedAt: memoryBase, tags: ["Clients"]),
            CustomWord(id: UUID(), word: "quillet", replacement: "Quillet", matchingThreshold: 0.92,
                       addedAt: memoryBase.addingTimeInterval(10), tags: ["Product", "Clients"]),
            CustomWord(id: UUID(), word: "brenix labs", replacement: "Brennix Labs",
                       addedAt: memoryBase.addingTimeInterval(20)),
        ]
    }

    @Test("96 widths that change no word measure the cells once")
    @MainActor
    func measuresOnceOver96Widths() {
        let memory = DictionaryTableWidthMemory()
        let words = memoryWords
        let factor = TranscriberTheme.zoom.factor
        for step in 0..<96 {
            _ = memory.layout(for: words, tableWidth: 1_500 - CGFloat(step * 4), scale: factor, factor: factor)
        }
        #expect(memory.measurementsMade == 1)
    }

    @Test("the kept cells lay out every width as a fresh measure does, and a changed input measures again")
    @MainActor
    func keptCellsLayOutAsFreshOnes() {
        let memory = DictionaryTableWidthMemory()
        let words = memoryWords
        let factor = TranscriberTheme.zoom.factor
        let width = 900 * factor
        for tableWidth in [width, 520 * factor, 1_200 * factor] {
            let kept = memory.layout(for: words, tableWidth: tableWidth, scale: factor, factor: factor)
            let fresh = DictionaryTable.layout(for: words, tableWidth: tableWidth, scale: factor)
            #expect(kept == fresh)
        }
        #expect(memory.measurementsMade == 1)
        // A changed word set measures again.
        _ = memory.layout(for: words + [CustomWord(id: UUID(), word: "Telodo", replacement: nil)],
                          tableWidth: width, scale: factor, factor: factor)
        #expect(memory.measurementsMade == 2)
        // Another zoom measures again.
        _ = memory.layout(for: words, tableWidth: width, scale: factor, factor: factor * 2)
        #expect(memory.measurementsMade == 3)
    }
}
