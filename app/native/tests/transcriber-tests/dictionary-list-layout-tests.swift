// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary List Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

extension DictionaryBrowserTests {
    private static let base = Date(timeIntervalSince1970: 1_800_000_000)

    private static func id(_ index: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index))!
    }

    @Test("The Dictionary keys are free in the app menu and distinct")
    func listKeysAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in DictionaryShortcuts.listShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
        #expect(Set(DictionaryShortcuts.listShortcuts).count == DictionaryShortcuts.listShortcuts.count)
        #expect(DictionaryShortcuts.add.label == "⇧⌘N")
        #expect(DictionaryShortcuts.select.label == "⇧⌘↵")
        #expect(DictionaryShortcuts.delete.label == "⌃X")
        #expect(DictionaryShortcuts.exportFile.label == "⌘E")
        #expect(DictionaryShortcuts.exportFile == MeetingDetailShortcuts.export)
        // Select All belongs to the Edit menu; the list's own monitor answers it, so it is drawn
        // as menu-owned and kept out of the keys above.
        #expect(DictionaryShortcuts.selectAll.isOwned(by: menu))
        // The mockup's Command-M is the Window menu's Minimize, so the threshold takes Shift too.
        #expect(TranscriberShortcut("m", .command).isOwned(by: menu))
    }

    @Test("A threshold reads as the band the filter puts it in, and presets match exact values")
    func thresholdBands() {
        #expect(DictionaryThresholdPreset.band(for: 0.85) == .standard)
        #expect(DictionaryThresholdPreset.band(for: 0.92) == .strict)
        #expect(DictionaryThresholdPreset.band(for: 0.78) == .loose)
        #expect(DictionaryThresholdPreset.matches(0.95) == .strict)
        #expect(DictionaryThresholdPreset.matches(0.92) == nil)
        #expect(DictionaryListLogic.bandChip(for: 0.85) == "Default")
        #expect(DictionaryListLogic.bandChip(for: 0.78) == "Loose")
        for preset in DictionaryThresholdPreset.allCases {
            #expect(CustomWord.thresholdRange.contains(preset.value))
            #expect(DictionaryThresholdPreset.band(for: preset.value) == preset)
        }
    }

    @Test("The scope chip names the one filter that is on, or counts them")
    func scopeLabel() {
        let tags = [DictionaryTagCount(tag: "Clients", count: 2)]
        var query = DictionaryQuery()
        query.search = "zor"
        #expect(DictionaryListLogic.scopeLabel(query, tagCounts: tags) == "All words")
        query.tag = .tag("clients")
        #expect(DictionaryListLogic.scopeLabel(query, tagCounts: tags) == "Clients")
        query.threshold = .loose
        #expect(DictionaryListLogic.scopeLabel(query, tagCounts: tags) == "2 filters")
        var stale = DictionaryQuery()
        stale.tag = .tag("Gone")
        #expect(DictionaryListLogic.scopeLabel(stale, tagCounts: tags) == "All words")
        #expect(DictionaryListLogic.headerCount(visible: 6, total: 6) == "6")
        // The sort has its own chip now, so the filter chip never names it.
        var sorted = DictionaryQuery()
        sorted.sort = .alphabetical
        #expect(DictionaryListLogic.scopeLabel(sorted, tagCounts: tags) == "All words")
        sorted.tag = .tag("Clients")
        #expect(DictionaryListLogic.scopeLabel(sorted, tagCounts: tags) == "Clients")
        #expect(DictionaryListLogic.searchPlaceholder == "Search words…")
        #expect(DictionaryListLogic.headerCount(visible: 3, total: 35) == "3 of 35")
        #expect(DictionaryListLogic.fittingPlaceholder("Search words…", room: 1_000) == "Search words…")
        #expect(DictionaryListLogic.fittingPlaceholder("Search words…", room: 60 * TranscriberTheme.zoom.factor) == "Search")
        #expect(DictionaryListLogic.fittingPlaceholder("Search words…", room: 10) == "")
    }

    @Test("A search tints the same text in a word and its replacement that the filter matched")
    func searchHighlightFollowsTheFilter() {
        #expect(TranscriberSearchHighlightLogic.terms(in: "   ").isEmpty)
        #expect(TranscriberSearchHighlightLogic.terms(in: " k ").isEmpty)
        var query = DictionaryQuery()
        query.search = " zoe "
        let word = CustomWord(word: "Zoë", replacement: "Zoey Park")
        #expect(DictionaryBrowser.matches(word, query: query))
        let terms = TranscriberSearchHighlightLogic.terms(in: query.search)
        let wordRanges = TranscriberSearchHighlightLogic.ranges(in: word.word, terms: terms)
        #expect(wordRanges.map { String(word.word[$0]) } == ["Zoë"])
        let replacement = word.replacement ?? ""
        #expect(TranscriberSearchHighlightLogic.ranges(in: replacement, terms: terms).map { String(replacement[$0]) } == ["Zoe"])
        let tinted = TranscriberSearchHighlightLogic.attributed(word.word, terms: terms)
        #expect(tinted.runs.contains { $0.backgroundColor == TranscriberTheme.searchHighlight })
    }

    @Test("A click selects one word; Command marks and unmarks; Shift marks the run from the anchor")
    func clickSelection() {
        let order = (1...5).map(Self.id)
        let plain = DictionaryListLogic.clicked(order[2], command: false, shift: false, marked: [order[0]], anchor: order[0], order: order)
        #expect(plain.marked.isEmpty && plain.anchor == order[2])
        let first = DictionaryListLogic.clicked(order[3], command: true, shift: false, marked: [], anchor: order[1], order: order)
        #expect(first.marked == [order[1], order[3]])
        let off = DictionaryListLogic.clicked(order[3], command: true, shift: false, marked: first.marked, anchor: order[3], order: order)
        #expect(off.marked == [order[1]])
        let run = DictionaryListLogic.clicked(order[0], command: false, shift: true, marked: [], anchor: order[2], order: order)
        #expect(run.marked == Set(order[0...2]) && run.anchor == order[2])
    }

    @Test("A cell holding the keyboard takes Return, Escape and Command-K only; the table clears marks before the search")
    func keyOutcomes() {
        #expect(DictionaryListLogic.outcome(for: .activate, cellFocused: true, hasMarked: false, hasQuery: false, hasRows: true) == .commitCell)
        #expect(DictionaryListLogic.outcome(for: .escape, cellFocused: true, hasMarked: false, hasQuery: true, hasRows: true) == .escapeCell)
        #expect(DictionaryListLogic.outcome(for: .moveDown, cellFocused: true, hasMarked: false, hasQuery: false, hasRows: true) == .ignore)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.actions), cellFocused: true,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .toggleActions)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.duplicate), cellFocused: true,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .ignore)
        #expect(DictionaryListLogic.outcome(for: .activate, cellFocused: false, hasMarked: false, hasQuery: false, hasRows: true) == .edit)
        #expect(DictionaryListLogic.outcome(for: .activate, cellFocused: false, hasMarked: false, hasQuery: false, hasRows: false) == .ignore)
        // Return with words marked opens Set match instead of editing one and dropping the marks.
        #expect(DictionaryListLogic.outcome(for: .activate, cellFocused: false, hasMarked: true, hasQuery: false, hasRows: true) == .openMatch)
        #expect(DictionaryListLogic.outcome(for: .escape, cellFocused: false, hasMarked: true, hasQuery: true, hasRows: true) == .clearMarked)
        #expect(DictionaryListLogic.outcome(for: .escape, cellFocused: false, hasMarked: false, hasQuery: true, hasRows: true) == .clearQuery)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.actions), cellFocused: false,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .toggleActions)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.duplicate), cellFocused: false,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .action(DictionaryShortcuts.duplicate))
    }

    @Test("Shift-Command-Return marks word after word from the keyboard, and Command-A only where no text is selected")
    func keyboardMarking() {
        let order = (1...3).map(Self.id)
        var marked: Set<UUID> = []
        var cursor = order.first
        for _ in 0..<2 {
            let outcome = DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.select), cellFocused: false,
                                                      hasMarked: !marked.isEmpty, hasQuery: false, hasRows: true)
            #expect(outcome == .toggleMark)
            if let current = cursor { marked.insert(current) }
            cursor = TranscriberListSelection.moved(cursor, in: order, by: 1)
        }
        #expect(marked == [order[0], order[1]])
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.select), cellFocused: false,
                                            hasMarked: true, hasQuery: false, hasRows: false) == .ignore)
        #expect(DictionaryListLogic.selectAllApplies(focus: .singleLineField, fieldIsEmpty: true, isEditing: false))
        #expect(DictionaryListLogic.selectAllApplies(focus: .none, fieldIsEmpty: true, isEditing: false))
        #expect(!DictionaryListLogic.selectAllApplies(focus: .singleLineField, fieldIsEmpty: false, isEditing: false))
        #expect(!DictionaryListLogic.selectAllApplies(focus: .singleLineField, fieldIsEmpty: true, isEditing: true))
    }

    @Test("Saving an edit keeps the word's id, date and tags, and an unchanged or empty word stores nothing")
    func editDraft() {
        let original = CustomWord(id: Self.id(1), word: "fenkaru", replacement: "Fen-Karu", addedAt: Self.base, tags: ["Team"])
        var draft = DictionaryEditDraft(editing: original)
        #expect(draft.committed(original: original, now: Self.base) == nil)
        draft.replacement = "  "
        draft.threshold = 0.9
        let saved = draft.committed(original: original, now: Self.base.addingTimeInterval(60))
        #expect(saved?.id == original.id && saved?.addedAt == original.addedAt && saved?.tags == ["Team"])
        #expect(saved?.replacement == nil && saved?.matchingThreshold == 0.9)
        draft.word = " "
        #expect(!draft.canSave && draft.committed(original: original, now: Self.base) == nil)
        let added = DictionaryEditDraft(word: " Zorvane ").committed(original: nil, now: Self.base)
        #expect(added?.word == "Zorvane" && added?.replacement == nil && added?.matchingThreshold == 0.85)
    }

    @Test("A bulk threshold is clamped and a duplicate lands after its original with a new id")
    func bulkThresholdAndDuplicate() {
        let words = [
            CustomWord(id: Self.id(1), word: "quillet", replacement: "Quillet", addedAt: Self.base, tags: ["Product"]),
            CustomWord(id: Self.id(2), word: "Telodo", replacement: nil, matchingThreshold: 0.78, addedAt: Self.base),
        ]
        let set = DictionaryEdits.setting(threshold: 0.5, for: [Self.id(2)], in: words)
        #expect(set[1].matchingThreshold == CustomWord.thresholdRange.lowerBound && set[0] == words[0])
        let now = Self.base.addingTimeInterval(120)
        let result = DictionaryEdits.duplicating(id: Self.id(1), in: words, now: now)
        #expect(result?.words.count == 3 && result?.words[1].id == result?.copyID)
        #expect(result?.copyID != Self.id(1) && result?.words[1].word == "quillet" && result?.words[1].tags == ["Product"])
        #expect(result?.words[1].addedAt == now)
        #expect(DictionaryEdits.duplicating(id: Self.id(9), in: words, now: now) == nil)
        // A row now shows three tags before it counts the rest.
        let chips = DictionaryListLogic.tagChips(["A", "B", "C", "D"])
        #expect(chips.shown == ["A", "B", "C"] && chips.overflow == 1)
        #expect(DictionaryListLogic.tagChips(["A", "B", "C"]).overflow == 0)
    }

    @Test("The tag pages keep every id unique, whatever the tags are named")
    func tagPageIDsStayUnique() {
        // Tags named after the fixed choices once took their ids, so the arrows stuck and
        // Return ran the fixed choice.
        let tags = ["all", "untagged", "new", "any", "create", "named-all", "Product"]
        let filter = DictionaryActionIDs.tagFilterPage(tags: tags)
        #expect(Set(filter).count == filter.count)
        #expect(filter.prefix(2) == [DictionaryActionIDs.tagFilterAll, DictionaryActionIDs.tagFilterUntagged])
        let add = DictionaryActionIDs.addTagPage(tags: tags)
        #expect(Set(add).count == add.count && add.last == DictionaryActionIDs.newTag)
        let remove = tags.map(DictionaryActionIDs.removeTag)
        #expect(Set(remove).count == remove.count)
        #expect(DictionaryActionIDs.addTagPage(tags: []) == [DictionaryActionIDs.newTag])
    }

    @Test("The tags panel has one glyph column: the ticks, with the plus of Add tag under them")
    @MainActor
    func tagsPanelOneGlyphColumn() throws {
        let word = CustomWord(word: "fenkaru", replacement: nil, tags: ["Product"])
        let sections = DictionaryListLogic.tagsPanelSections(for: word, allTags: ["Clients", "Product"], id: "tags",
                                                             onToggle: { _ in }, onAdd: {})
        let rows = TranscriberActionPanelLogic.flattened(sections)
        let shows = TranscriberActionPanelLogic.showsMarkColumn(sections)
        #expect(shows)
        #expect(rows.map(\.symbol) == ["", "", "plus"])
        let add = try #require(rows.last)
        #expect(TranscriberActionPanelLogic.drawsSymbolInMarkColumn(add, showsMarkColumn: shows))
        // With no tag to tick there is no column, and Add tag keeps its plus as an icon.
        let bare = DictionaryListLogic.tagsPanelSections(for: CustomWord(word: "fenkaru", replacement: nil, tags: []),
                                                         allTags: [], id: "tags", onToggle: { _ in }, onAdd: {})
        let alone = TranscriberActionPanelLogic.showsMarkColumn(bare)
        #expect(!alone)
        #expect(!TranscriberActionPanelLogic.drawsSymbolInMarkColumn(add, showsMarkColumn: alone))
        #expect(add.symbol == "plus")
    }

    @Test("An unchanged copy commits nothing, so the list drops it as Escape would")
    func unchangedCopyCommitsNothing() {
        let copy = CustomWord(id: Self.id(3), word: "quillet", replacement: "Quillet", addedAt: Self.base, tags: ["Product"])
        #expect(DictionaryEditDraft(editing: copy).committed(original: copy, now: Self.base) == nil)
        var changed = DictionaryEditDraft(editing: copy)
        changed.word = "quillets"
        #expect(changed.committed(original: copy, now: Self.base)?.word == "quillets")
    }

    @Test("A click on a marked row's check box toggles that word and keeps the other marks")
    func checkBoxClickKeepsTheOtherMarks() {
        let order = [Self.id(1), Self.id(2), Self.id(3)]
        let marks = Set(order)
        func hits(_ x: CGFloat, marks shown: Bool = true) -> Bool {
            DictionaryListLogic.clickHitsMark(x: x, showsMarks: shown, inset: 10, boxWidth: 22, spacing: 10)
        }
        #expect(hits(12) && hits(31) && hits(36))
        #expect(!hits(38) && !hits(140) && !hits(-1))
        #expect(!hits(12, marks: false))
        // The box once also ran the row's plain click, which keeps no marks at all.
        #expect(DictionaryListLogic.clicked(Self.id(2), command: false, shift: false, marked: marks,
                                            anchor: Self.id(1), order: order).marked.isEmpty)
        #expect(DictionaryListLogic.clicked(Self.id(2), command: true, shift: false, marked: marks,
                                            anchor: Self.id(1), order: order).marked == [Self.id(1), Self.id(3)])
    }

    @Test("A click in the box of a list with nothing marked marks that word alone")
    func firstMarkNeedsNoModifier() {
        // The rows draw their box at rest, so the row reads a click there as the box's.
        #expect(DictionaryListLogic.clickHitsMark(x: 12, showsMarks: true, inset: 10, boxWidth: 22, spacing: 10))
        #expect(!DictionaryListLogic.clickHitsMark(x: 60, showsMarks: true, inset: 10, boxWidth: 22, spacing: 10))
    }

    @Test("A new or renamed word may not repeat a stored one, whatever its capitals")
    func duplicatesAreFoundWithoutCase() {
        let words = [CustomWord(id: Self.id(1), word: "Silparth", replacement: nil),
                     CustomWord(id: Self.id(2), word: "fenkaru", replacement: nil)]
        // Adding: fails when a spelling that differs only in capitals or spaces is stored twice.
        #expect(DictionaryListLogic.duplicate(of: " silparth ", in: words)?.id == Self.id(1))
        #expect(DictionaryListLogic.duplicate(of: "Silparthe", in: words) == nil)
        #expect(DictionaryListLogic.duplicate(of: "  ", in: words) == nil)
        // Renaming: onto another word is refused, and a word may keep its own name.
        #expect(DictionaryListLogic.duplicate(of: "FENKARU", in: words, excluding: Self.id(1))?.id == Self.id(2))
        #expect(DictionaryListLogic.duplicate(of: "SILPARTH", in: words, excluding: Self.id(1)) == nil)
        #expect(DictionaryListLogic.duplicateMessage(for: "Silparth")
                == "Silparth already exists. Enter a different spelling or open the existing word.")
    }

    @Test("Tags set on the new word row are stored with it, and an edit keeps a word's tags")
    func draftTagsAreStored() throws {
        let added = try #require(DictionaryEditDraft(word: "Zorvane", tags: ["Team"]).committed(original: nil, now: Self.base))
        #expect(added.tags == ["Team"])
        let renamed = try #require(DictionaryTable.applying("Zorvan", to: .word, of: added))
        #expect(renamed.tags == ["Team"])
    }

    @Test("A narrow Dictionary gives up the meter and then the band before Same as heard is cut")
    @MainActor
    func narrowMatchColumnGivesWay() {
        let words = [CustomWord(id: Self.id(1), word: "Zorvane", replacement: nil)]
        let need = DictionaryTable.replacementNeed(scale: 1)
        let wide = DictionaryTable.layout(for: words, tableWidth: 900, scale: 1)
        #expect((wide.width(.threshold) ?? 0) >= DictionaryTable.matchWidth)
        // The table beside the compact rail of a 620 point window, and narrower.
        for width in [CGFloat(360), 320, 290] {
            let narrow = DictionaryTable.layout(for: words, tableWidth: width, scale: 1)
            let match = narrow.width(.threshold) ?? 0
            // Fails when the meter stays while "Same as heard" is cut.
            #expect((narrow.width(.replacement) ?? 0) >= need || match < DictionaryTable.bandMatchWidth, "\(width)")
        }
        // The name stands over the words, past the arrow that leads them.
        let replacement = DictionaryTable.columns.first { $0.key == .replacement }
        #expect(replacement?.headerInset == DictionaryTable.arrowGutter)
    }

    @Test("A replacement longer than Same as heard is whole while a column can still give way or lend")
    @MainActor
    func longerReplacementIsNotCut() {
        let words = [
            CustomWord(id: Self.id(1), word: "Fixture word 36", replacement: "Fixture Word 36"),
            CustomWord(id: Self.id(2), word: "featherstone winterbourne collaborative",
                       replacement: "Featherstone-Winterbourne Collaborative of Lower Marlow",
                       tags: ["Product", "Clients"]),
            CustomWord(id: Self.id(3), word: "Zorvane", replacement: nil),
        ]
        let short = TranscriberTableMeasurement.preferredWidth(
            header: DictionarySortKey.replacement.title, values: [words[0].replacement ?? ""],
            cellSize: TranscriberListMetrics.titleSize, extra: DictionaryTable.arrowGutter)
        for width in [CGFloat(900), 620, 578, 508] {
            let layout = DictionaryTable.layout(for: words, tableWidth: width, scale: 1)
            #expect((layout.width(.replacement) ?? 0) >= short.rounded(.down), "\(width)")
        }
        // The long word lends its surplus, so the wide table gives up no whole column for this.
        let wide = DictionaryTable.layout(for: words, tableWidth: 620, scale: 1)
        #expect(wide.shows(.tags))
    }

    @Test("A Match column at its floor keeps its meter and band word at every zoom step")
    func matchFloorSurvivesRounding() {
        for scale in [0.67, 0.8, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2] as [CGFloat] {
            for form in [DictionaryTable.MatchForm.meter, .band] {
                let columns = DictionaryTable.columns.map { column in
                    var column = column
                    if column.key == .threshold { column.minWidth = form.minWidth }
                    return column
                }
                // Nothing is measured, so a wide table gives Match exactly its floor, rounded down.
                let width = TranscriberInlineTableLayout.layout(columns, tableWidth: 2000, scale: scale)
                    .width(.threshold)
                // Fails at 67, 80, 90 and 110 percent when the width meets the unrounded floor.
                #expect(DictionaryTable.fits(form, columnWidth: width, scale: scale), "\(form) at \(scale)")
            }
        }
        // A column a point under the floor still gives the band word up.
        #expect(!DictionaryTable.fits(.band, columnWidth: 104, scale: 1.1))
    }

    @Test("At the operator's window no value is cut: the match gives way first and the tags count when a pair has no room")
    @MainActor
    func operatorWindowKeepsValuesWhole() {
        let words = SampleLibrary.dictionaryWords
        let measured = DictionaryTable.measuredWidths(for: words)
        // The table at 150 percent in the operator's two windows, in points at 100 percent.
        for width in [CGFloat(578), 508] {
            let layout = DictionaryTable.layout(for: words, tableWidth: width, scale: 1)
            #expect(layout.shows(.tags), "\(width)")
            #expect((layout.width(.replacement) ?? 0) >= min(measured[.replacement] ?? 0, DictionaryTable.replacementNeed(scale: 1)).rounded(.down), "\(width)")
            #expect((layout.width(.word) ?? 0) >= min(measured[.word] ?? 0, DictionaryTable.wordRoom).rounded(.down), "\(width)")
            for word in words where !word.tags.isEmpty {
                let room = layout.width(.tags) ?? 0
                // Fails when chips are drawn in a column that cuts them.
                switch DictionaryListLogic.tagCell(tags: word.tags, columnWidth: room) {
                case .chips(let tags): #expect(DictionaryTable.chipsWidth(tags) <= room, "\(word.word) at \(width)")
                case .countButton:
                    #expect(DictionaryTable.countButtonWidth(word.tags.count).rounded(.down) <= room, "\(word.word) at \(width)")
                }
            }
        }
    }

    @Test("Nothing found names the search, and one button brings back every word")
    func nothingFoundWords() {
        var query = DictionaryQuery()
        query.search = "moonlit"
        #expect(DictionaryListLogic.nothingFound(query: query, total: 6)
            == .init(title: "No words match “moonlit”", detail: "Clear the search to see all six words.", action: "Clear search"))
        query.threshold = .strict
        #expect(DictionaryListLogic.nothingFound(query: query, total: 60).action == "Show all words")
        query.search = "  "
        #expect(DictionaryListLogic.nothingFound(query: query, total: 1)
            == .init(title: "No words match the filters", detail: "Clear the filters to see the one word.", action: "Clear filters"))
    }
}
