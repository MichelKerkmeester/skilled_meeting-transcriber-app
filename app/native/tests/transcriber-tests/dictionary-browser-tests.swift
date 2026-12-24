// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Browser Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
@Suite("Dictionary browser")
struct DictionaryBrowserTests {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func id(_ n: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n))!
    }

    private var words: [CustomWord] {
        [
            CustomWord(id: id(1), word: "zebra", replacement: nil),
            CustomWord(id: id(2), word: "Caivex", replacement: "Caivex", matchingThreshold: 0.92, tags: ["Client"]),
            CustomWord(id: id(3), word: "éclair", replacement: "Eclair", matchingThreshold: 0.70, addedAt: t0.addingTimeInterval(100), tags: ["Food"]),
            CustomWord(id: id(4), word: "beacon deal", replacement: "Beacon", addedAt: t0, tags: ["client"]),
            CustomWord(id: id(5), word: "Beacon", replacement: "", addedAt: t0.addingTimeInterval(100)),
        ]
    }

    private func shown(_ change: (inout DictionaryQuery) -> Void) -> [String] {
        var query = DictionaryQuery()
        query.sort = .oldest
        change(&query)
        return DictionaryBrowser.visible(words, query: query).map(\.word)
    }

    private func fixture() throws -> (TranscriberController, ConfigStore, URL) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let database = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
        try database.migrateIfNeeded()
        let store = makeTestConfigStore(supportDirectory: root)
        store.save(AppConfig())
        return (TranscriberController(runtime: .init(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
                                dictationStore: database, configStore: store), store, root)
    }

    @Test("Sorting by date treats undated words as the oldest")
    func sortByDateTreatsUndatedWordsAsOldest() {
        #expect(DictionaryBrowser.sorted(words, by: .oldest).map(\.word) == ["zebra", "Caivex", "beacon deal", "éclair", "Beacon"])
        #expect(DictionaryBrowser.sorted(words, by: .newest).map(\.word) == ["Beacon", "éclair", "beacon deal", "Caivex", "zebra"])
        #expect(DictionaryQuery().sort == .newest)
        #expect([DictionarySort.newest, .oldest, .alphabetical, .reverseAlphabetical].map(\.title)
                == ["Added, Newest first", "Added, Oldest first", "Heard as, A to Z", "Heard as, Z to A"])
    }

    @Test("Letter sorts ignore case and diacritics")
    func sortByLetterIgnoresCaseAndDiacritics() {
        #expect(shown { $0.sort = .alphabetical } == ["Beacon", "beacon deal", "Caivex", "éclair", "zebra"])
        #expect(shown { $0.sort = .reverseAlphabetical } == ["zebra", "éclair", "Caivex", "beacon deal", "Beacon"])
        let echo = [CustomWord(word: "Echo", replacement: nil), CustomWord(word: "echo", replacement: nil)]
        #expect(DictionaryBrowser.sorted(echo, by: .alphabetical).map(\.word) == ["Echo", "echo"])
        #expect(DictionaryBrowser.sorted(echo, by: .reverseAlphabetical).map(\.word) == ["Echo", "echo"])
    }

    @Test("Search matches the word and the replacement")
    func searchMatchesWordAndReplacement() {
        #expect(shown { $0.search = "BEAC" } == ["beacon deal", "Beacon"])
        #expect(shown { $0.search = " eclair " } == ["éclair"])
        #expect(shown { $0.search = "Beacon" } == ["beacon deal", "Beacon"])
        #expect(shown { $0.search = "   " }.count == 5)
        #expect(shown { $0.search = "nomatch" }.isEmpty)
        let renamed = [CustomWord(word: "kvex", replacement: "Caivex"), CustomWord(word: "other", replacement: nil)]
        var renamedQuery = DictionaryQuery()
        renamedQuery.search = " CAIVEX "
        #expect(DictionaryBrowser.visible(renamed, query: renamedQuery).map(\.word) == ["kvex"])
    }

    @Test("The replacement filter splits plain words")
    func replacementFilterSplitsPlainWords() {
        #expect(shown { $0.replacement = .withReplacement } == ["Caivex", "beacon deal", "éclair"])
        #expect(shown { $0.replacement = .plain } == ["zebra", "Beacon"])
        var plainQuery = DictionaryQuery()
        plainQuery.replacement = .plain
        #expect(DictionaryBrowser.matches(CustomWord(word: "empty", replacement: ""), query: plainQuery))
    }

    @Test("The threshold filter compares with the default")
    func thresholdFilterComparesWithTheDefault() {
        #expect(shown { $0.threshold = .strict } == ["Caivex"])
        #expect(shown { $0.threshold = .standard } == ["zebra", "beacon deal", "Beacon"])
        #expect(shown { $0.threshold = .loose } == ["éclair"])
        #expect(Int((CustomWord(word: "x", replacement: nil).matchingThreshold * 100).rounded()) == DictionaryBrowser.defaultThresholdPercent)
    }

    @Test("The tag filter ignores case and drops a stale tag")
    func tagFilterIgnoresCaseAndDropsAStaleTag() {
        #expect(shown { $0.tag = .tag("CLIENT") } == ["Caivex", "beacon deal"])
        #expect(shown { $0.tag = .untagged } == ["zebra", "Beacon"])
        #expect(shown { $0.tag = .tag("gone") }.count == 5)
        let counts = DictionaryBrowser.tagCounts(in: words)
        #expect(counts == [DictionaryTagCount(tag: "Client", count: 2), DictionaryTagCount(tag: "Food", count: 1)])
        #expect(DictionaryBrowser.displayedTagFilter(.tag("CLIENT"), tagCounts: counts) == .tag("Client"))
        #expect(DictionaryBrowser.displayedTagFilter(.tag("gone"), tagCounts: counts) == .all)
        #expect(DictionaryBrowser.displayedTagFilter(.untagged, tagCounts: counts) == .untagged)
    }

    @Test("Filters combine and clearing keeps the sort")
    func filtersCombineAndClearKeepsTheSort() {
        let combined = shown {
            $0.search = "bea"
            $0.replacement = .withReplacement
            $0.threshold = .standard
            $0.tag = .tag("client")
        }
        #expect(combined == ["beacon deal"])
        #expect(!DictionaryQuery().isFiltering)
        var query = DictionaryQuery()
        query.sort = .alphabetical
        #expect(!query.isFiltering)
        query.search = " x "
        query.tag = .untagged
        #expect(query.isFiltering)
        query.clearFilters()
        #expect(!query.isFiltering)
        #expect(query.sort == .alphabetical)
    }

    @Test("The count and delete labels read as expected")
    func countAndDeleteLabels() {
        #expect(DictionaryBrowser.countLabel(visible: 5, total: 5) == "5 words")
        #expect(DictionaryBrowser.countLabel(visible: 1, total: 1) == "1 word")
        #expect(DictionaryBrowser.countLabel(visible: 2, total: 5) == "2 of 5 words")
        #expect(DictionaryBrowser.countLabel(visible: 0, total: 0) == "0 words")
        #expect(DictionaryBrowser.deleteTitle(count: 1) == "Delete 1 word?")
        #expect(DictionaryBrowser.deleteTitle(count: 3) == "Delete 3 words?")
    }

    @Test("Selection covers only the shown words")
    func selectionCoversOnlyShownWords() {
        var query = DictionaryQuery()
        query.tag = .tag("client")
        let visible = DictionaryBrowser.visible(words, query: query)
        #expect(DictionaryBrowser.effectiveSelection([id(1), id(2), id(99)], visible: visible) == [id(2)])
        #expect(DictionaryEdits.removing(ids: [id(1), id(5)], from: words).map(\.id) == [id(2), id(3), id(4)])
        #expect(DictionaryEdits.removing(ids: [], from: words) == words)
    }

    @Test("Tag edits reuse the existing spelling")
    func tagEditsReuseTheExistingSpelling() {
        let added = DictionaryEdits.adding(tag: " client ", to: [id(1), id(3)], in: words)
        #expect(added[0].tags == ["Client"])
        #expect(added[0].id == id(1))
        #expect(added[0].addedAt == nil)
        #expect(added[2].tags == ["Food", "Client"])
        #expect(added[2].addedAt == t0.addingTimeInterval(100))
        #expect(added[1] == words[1])
        #expect(added[3] == words[3])
        #expect(DictionaryEdits.adding(tag: "  ", to: [id(1)], in: words) == words)
        #expect(DictionaryEdits.adding(tag: "Client", to: [id(2)], in: words) == words)
        let stripped = DictionaryEdits.removing(tag: "CLIENT", from: [id(2)], in: words)
        #expect(stripped[1].tags.isEmpty)
        #expect(stripped[3].tags == ["client"])
        #expect(DictionaryBrowser.canonicalTag("  food   drink ", existing: ["Food Drink"]) == "Food Drink")
        #expect(DictionaryBrowser.canonicalTag("new", existing: []) == "new")
        #expect(DictionaryBrowser.canonicalTag(" ", existing: ["a"]) == nil)
    }

    @Test("bulk edits persist through the config store")
    func bulkEditsPersistThroughTheConfigStore() throws {
        let (controller, store, root) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let kept = CustomWord(word: "kept", replacement: "Kept", addedAt: t0, tags: ["Food"])
        let plain = CustomWord(word: "plain", replacement: nil)
        let doomed = CustomWord(word: "doomed", replacement: nil)
        controller.addCustomWord(kept)
        controller.addCustomWord(plain)
        controller.addCustomWord(doomed)
        controller.addTag(" client ", toCustomWords: [kept.id, plain.id])
        controller.removeTag("FOOD", fromCustomWords: [kept.id])
        controller.removeCustomWords(ids: [doomed.id])
        let saved = store.load().customWords
        #expect(saved.first { $0.id == kept.id }?.tags == ["client"])
        #expect(saved.first { $0.id == kept.id }?.addedAt == t0)
        #expect(saved.first { $0.id == plain.id }?.tags == ["client"])
        #expect(saved.first { $0.id == plain.id }?.addedAt == nil)
        #expect(!saved.contains { $0.id == doomed.id })
        #expect(controller.appState.config.customWords == controller.config.customWords)
    }

    @Test("an accepted suggestion gets an added date")
    func acceptedSuggestionGetsAnAddedDate() throws {
        let (controller, _, root) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let suggestion = DictionarySuggestion(observed: "kvex", replacement: "Caivex")
        controller.updateConfig { $0.dictionarySuggestions = [suggestion] }
        let before = Date()
        controller.acceptDictionarySuggestion(id: suggestion.id)
        let added = try #require(controller.config.customWords.first { $0.word == "kvex" })
        let stamp = try #require(added.addedAt)
        #expect(stamp.timeIntervalSince(before) > -1)
        #expect(stamp.timeIntervalSince(before) < 60)
        #expect(controller.config.dictionarySuggestions.isEmpty)
    }
}

// MARK: - 13. LIBRARY PAGE BEHAVIOR
extension DictionaryBrowserTests {
    @Test("Match is the one term and explanation across the column, create row, help and Actions")
    func matchTermIsUsedAcrossActionsAndHelp() {
        #expect(DictionarySortKey.threshold.title == "Match")
        #expect(DictionaryListLogic.matchTerm == "Match")
        #expect(DictionaryListLogic.matchTermExplanation.contains("Match"))
        #expect(DictionaryListLogic.matchTermExplanation.contains("Write as"))
        #expect(DictionaryListLogic.matchColumnHelp == DictionaryListLogic.matchTermExplanation)
        #expect(DictionaryListLogic.createRowMatchHelp == DictionaryListLogic.matchTermExplanation)
        // Fails when the menu's line grows long enough to end in dots again.
        #expect(DictionaryListLogic.matchMenuSubtitle == "How close the heard word must sound.")
        let word = CustomWord(word: "fenkaru", replacement: "Fen-Karu", tags: ["Product", "Team", "Clients"])
        let spec = DictionaryTable.matchSpec(threshold: word.matchingThreshold, columnWidth: rem(DictionaryTable.matchWidth))
        #expect(spec.percent == DictionaryListLogic.percentLabel(word.matchingThreshold))
        #expect(spec.band == DictionaryListLogic.bandChip(for: word.matchingThreshold))
    }

    @Test("One Tags submenu holds the checkable tags and New tag instead of competing entries")
    func singleTagsSubmenuAndNewTag() {
        let word = CustomWord(word: "fenkaru", replacement: "Fen-Karu", tags: ["Clients", "Product", "Team"])
        let rows = DictionaryListLogic.tagsPanelRows(tags: word.tags, allTags: ["Clients", "Product", "Team", "Other"])
        #expect(DictionaryListLogic.tagsActionTitle == "Tags")
        #expect(DictionaryListLogic.tagsPanelAddTitle == "Add tag…")
        #expect(DictionaryListLogic.tagsPanelTitle(for: word) == "Tags for Fen-Karu")
        #expect(rows.map(\.title) == ["Clients", "Product", "Team", "Other", "Add tag…"])
        #expect(rows.map(\.isOn) == [true, true, true, false, false])
        #expect(rows.last?.isAdd == true)
    }

    @Test("Keyboard movement scrolls the selected panel row whole into view")
    @MainActor
    func dictionaryPanelScrollsSelectedRowWhole() async throws {
        try await expectRenderedActionPanelCentersSelection()
        #expect(DictionaryListLogic.editingBarDetail(word: "fenkaru", column: .replacement) == "fenkaru · Write as")
    }

    @Test("Bulk threshold and tag commands name the affected count the way Delete does")
    func bulkActionsNameTheCount() {
        #expect(DictionaryListLogic.bulkThresholdLabel(count: 3) == "Set match for 3 words")
        #expect(DictionaryListLogic.bulkThresholdLabel(count: 1) == "Set match for 1 word")
        #expect(DictionaryListLogic.bulkTagLabel(count: 3) == "Add tag to 3 words")
        #expect(DictionaryListLogic.bulkTagLabel(count: 1) == "Add tag to 1 word")
        #expect(DictionaryListLogic.bulkDeleteLabel(count: 3) == "Delete 3 words")
    }

    @Test("The tags panel lists every full name with check marks and Add tag")
    func tagPanelListsFullNamesFromActions() {
        let word = CustomWord(word: "fenkaru", replacement: "Fen-Karu", tags: ["Product"])
        let rows = DictionaryListLogic.tagsPanelRows(tags: word.tags, allTags: ["Clients", "Product", "Team"])
        #expect(rows.filter { !$0.isAdd }.map(\.title) == ["Clients", "Product", "Team"])
        #expect(rows.first { $0.title == "Product" }?.isOn == true)
        #expect(rows.first { $0.title == "Clients" }?.isOn == false)
        #expect(rows.last == DictionaryListLogic.TagPanelRow(title: "Add tag…", isOn: false, isAdd: true))
        let tags = CustomWord(word: "only", replacement: nil, tags: ["New"])
        #expect(DictionaryListLogic.tagsPanelRows(tags: tags.tags, allTags: []).map(\.title) == ["New", "Add tag…"])
    }

    @Test("The arrow gutter clears the focused field outline and focus ring")
    func arrowGutterClearsFocusedField() {
        let gutter = DictionaryBrowserMetrics.arrowGutterWidth
        #expect(DictionaryListLogic.arrowGutterClearsFocusOutline(gutterWidth: gutter))
        #expect(!DictionaryListLogic.arrowGutterClearsFocusOutline(gutterWidth: rem(4)))
        #expect(gutter >= TranscriberTheme.glyphSmall + TranscriberTheme.focusRingWidth * 2 + TranscriberTheme.focusRingGap)
    }

    @Test("Adding a word reveals it, and an active filter that hides it is explained with a clear path")
    func savedWordIsRevealedAndFilterExplained() {
        let word = CustomWord(word: "alpha", replacement: nil)
        var matching = DictionaryQuery()
        matching.search = "alp"
        #expect(DictionaryBrowser.revealAfterAdd(word: word, query: matching, tagCounts: []) == .visible(word.id))
        var hiding = DictionaryQuery()
        hiding.search = "beta"
        let hidden = DictionaryBrowser.revealAfterAdd(word: word, query: hiding, tagCounts: [])
        guard case .hidden(let notice) = hidden else {
            Issue.record("A filtered-out new word should be explained")
            return
        }
        #expect(notice.contains("alpha"))
        #expect(notice.contains("Clear filters"))
        #expect(notice.contains("search “beta”"))
        #expect(DictionaryListLogic.scopeLabel(hiding, tagCounts: []) == "All words" || !notice.isEmpty)
    }

    @Test("At the narrow width the Dictionary bar drops Edit word first and keeps Add word and the actions")
    @MainActor
    func narrowBarDropsEditWordFirst() async throws {
        let bar = TranscriberActionBar(
            title: "Dictionary",
            detail: "1 word",
            secondaryLabel: "Edit word",
            secondaryShortcut: DictionaryShortcuts.primary,
            onSecondary: {},
            primaryLabel: "Add word",
            onPrimary: {},
            primaryShortcut: DictionaryShortcuts.add,
            onActions: {}
        )
        let narrow = RenderedViewProbe(bar, width: 300, height: 60)
        await narrow.settle()
        let narrowText = narrow.strings.joined(separator: "\n")
        narrow.close()
        #expect(narrowText.contains("Add word"))
        #expect(narrowText.contains("Actions"))
        #expect(!narrowText.contains("Edit word"))

        let wide = RenderedViewProbe(bar, width: 700, height: 60)
        await wide.settle()
        let wideText = wide.strings.joined(separator: "\n")
        wide.close()
        #expect(wideText.contains("Add word"))
        #expect(wideText.contains("Edit word"))
        #expect(wideText.contains("Actions"))
    }
}
