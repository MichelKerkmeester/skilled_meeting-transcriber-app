// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary List Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
import MuesliCore
@testable import MuesliNativeApp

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
        #expect(DictionaryShortcuts.add.label == "⌘N")
        #expect(DictionaryShortcuts.select.label == "⇧⌘↵")
        #expect(DictionaryShortcuts.delete.label == "⌃X")
        #expect(DictionaryShortcuts.exportFile.label == "⌘E")
        #expect(DictionaryShortcuts.exportFile == MeetingDetailShortcuts.export)
        // Select All belongs to the Edit menu; the list's own monitor answers it, so it is drawn
        // as menu-owned and kept out of the keys above.
        #expect(DictionaryShortcuts.selectAll.isOwned(by: menu))
        // The mockup's Command-M is the Window menu's Minimize, so the threshold takes Shift too.
        #expect(MuesliShortcut("m", .command).isOwned(by: menu))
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
        var sorted = DictionaryQuery()
        sorted.sort = .alphabetical
        #expect(DictionaryListLogic.scopeLabel(sorted, tagCounts: tags) == "All words · A to Z")
        sorted.tag = .tag("Clients")
        #expect(DictionaryListLogic.scopeLabel(sorted, tagCounts: tags) == "Clients · A to Z")
        #expect(DictionaryListLogic.searchPlaceholder(total: 6) == "Search 6 words…")
        #expect(DictionaryListLogic.searchPlaceholder(total: 0) == "Search words…")
        #expect(DictionaryListLogic.headerCount(visible: 3, total: 35) == "3 of 35")
    }

    @Test("A search tints the same text in a word and its replacement that the filter matched")
    func searchHighlightFollowsTheFilter() {
        #expect(DictionaryListLogic.highlightTerms("   ").isEmpty)
        #expect(DictionaryListLogic.highlightTerms(" k ") == ["k"])
        var query = DictionaryQuery()
        query.search = " zoe "
        let word = CustomWord(word: "Zoë", replacement: "Zoey Park")
        #expect(DictionaryBrowser.matches(word, query: query))
        let terms = DictionaryListLogic.highlightTerms(query.search)
        let wordRanges = SearchExcerptHighlight.ranges(in: word.word, terms: terms)
        #expect(wordRanges.map { String(word.word[$0]) } == ["Zoë"])
        let replacement = word.replacement ?? ""
        #expect(SearchExcerptHighlight.ranges(in: replacement, terms: terms).map { String(replacement[$0]) } == ["Zoe"])
        let tinted = SearchExcerptHighlight.attributed(word.word, terms: terms)
        #expect(tinted.runs.contains { $0.backgroundColor == MuesliTheme.searchMatch })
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

    @Test("An open editor takes Return, Escape and Command-K only; the list clears marks before the search")
    func keyOutcomes() {
        #expect(DictionaryListLogic.outcome(for: .activate, isEditing: true, hasMarked: false, hasQuery: false, hasRows: true) == .save)
        #expect(DictionaryListLogic.outcome(for: .escape, isEditing: true, hasMarked: false, hasQuery: true, hasRows: true) == .cancelEdit)
        #expect(DictionaryListLogic.outcome(for: .moveDown, isEditing: true, hasMarked: false, hasQuery: false, hasRows: true) == .ignore)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.actions), isEditing: true,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .toggleActions)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.duplicate), isEditing: true,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .ignore)
        #expect(DictionaryListLogic.outcome(for: .activate, isEditing: false, hasMarked: false, hasQuery: false, hasRows: true) == .edit)
        #expect(DictionaryListLogic.outcome(for: .activate, isEditing: false, hasMarked: false, hasQuery: false, hasRows: false) == .ignore)
        // Return with words marked opens their actions instead of editing one and dropping the marks.
        #expect(DictionaryListLogic.outcome(for: .activate, isEditing: false, hasMarked: true, hasQuery: false, hasRows: true) == .toggleActions)
        #expect(DictionaryListLogic.outcome(for: .escape, isEditing: false, hasMarked: true, hasQuery: true, hasRows: true) == .clearMarked)
        #expect(DictionaryListLogic.outcome(for: .escape, isEditing: false, hasMarked: false, hasQuery: true, hasRows: true) == .clearQuery)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.actions), isEditing: false,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .toggleActions)
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.duplicate), isEditing: false,
                                            hasMarked: false, hasQuery: false, hasRows: true) == .action(DictionaryShortcuts.duplicate))
    }

    @Test("Shift-Command-Return marks word after word from the keyboard, and Command-A only where no text is selected")
    func keyboardMarking() {
        let order = (1...3).map(Self.id)
        var marked: Set<UUID> = []
        var cursor = order.first
        for _ in 0..<2 {
            let outcome = DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.select), isEditing: false,
                                                      hasMarked: !marked.isEmpty, hasQuery: false, hasRows: true)
            #expect(outcome == .toggleMark)
            if let current = cursor { marked.insert(current) }
            cursor = MuesliListSelection.moved(cursor, in: order, by: 1)
        }
        #expect(marked == [order[0], order[1]])
        #expect(DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.select), isEditing: false,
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
        let chips = DictionaryListLogic.tagChips(["A", "B", "C"])
        #expect(chips.shown == ["A", "B"] && chips.overflow == 1)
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

    @Test("An unchanged copy commits nothing, so the list drops it as Escape would")
    func unchangedCopyCommitsNothing() {
        let copy = CustomWord(id: Self.id(3), word: "quillet", replacement: "Quillet", addedAt: Self.base, tags: ["Product"])
        #expect(DictionaryEditDraft(editing: copy).committed(original: copy, now: Self.base) == nil)
        var changed = DictionaryEditDraft(editing: copy)
        changed.word = "quillets"
        #expect(changed.committed(original: copy, now: Self.base)?.word == "quillets")
    }

    @Test("Editing another word saves or drops the open draft first, so typed text and a copy never linger")
    func editingAnotherWordHandsOffTheOpenDraft() {
        // Opening another word once replaced the draft outright: the typed text was lost and a
        // pending Duplicate copy stayed behind as a twin of its source.
        let open = CustomWord(id: Self.id(1), word: "quillet", replacement: "Quillet", addedAt: Self.base)
        var typed = DictionaryEditDraft(editing: open)
        typed.word = "quillets"
        #expect(DictionaryListLogic.editorHandoff(from: typed, opening: Self.id(2)) == .save)
        #expect(DictionaryListLogic.editorHandoff(from: typed, opening: Self.id(1)) == .keep)
        var emptied = typed
        emptied.word = "  "
        #expect(DictionaryListLogic.editorHandoff(from: emptied, opening: Self.id(2)) == .discard)
        #expect(DictionaryListLogic.editorHandoff(from: DictionaryEditDraft(), opening: Self.id(2)) == .discard)
        #expect(DictionaryListLogic.editorHandoff(from: nil, opening: Self.id(2)) == .none)
        // An untouched copy saves as nothing, the path that removes it again.
        let copy = DictionaryEditDraft(editing: open)
        #expect(DictionaryListLogic.editorHandoff(from: copy, opening: Self.id(2)) == .save)
        #expect(copy.committed(original: open, now: Self.base) == nil)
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
}
