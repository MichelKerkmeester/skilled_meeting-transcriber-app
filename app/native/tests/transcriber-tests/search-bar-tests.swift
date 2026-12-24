// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Search Bar Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

@Suite("Shared search bar, match counts and the search panel fade")
@MainActor
struct TranscriberSearchBarTests {
    private static let utc = TimeZone(identifier: "UTC")!
    private static let gb = Locale(identifier: "en_GB")
    private static let morning = Date(timeIntervalSince1970: 1_760_003_580)

    private static func result(_ kind: GlobalSearchKind, _ id: String, count: Int?) -> GlobalSearchResult {
        var result = GlobalSearchResult(kind: kind, sourceID: id, date: morning, title: "Item \(id)", excerpt: "",
                                        appName: "", bundleID: "", mediaAvailable: true)
        result.matchCount = count
        return result
    }

    // MARK: - Field

    @Test("Escape empties a field that holds text, and an empty field lets go of the caret")
    func escapeClearsThenReleases() {
        #expect(TranscriberSearchFieldLogic.escape(text: "alex") == .clear)
        #expect(TranscriberSearchFieldLogic.escape(text: " ") == .clear)
        #expect(TranscriberSearchFieldLogic.escape(text: "") == .release)
    }

    @Test("The clear button shows only with text, and clearing empties the query and keeps the caret")
    func clearButtonRules() {
        #expect(TranscriberSearchFieldLogic.showsClearButton(text: "alex"))
        #expect(TranscriberSearchFieldLogic.showsClearButton(text: " "))
        #expect(!TranscriberSearchFieldLogic.showsClearButton(text: ""))
        let cleared = TranscriberSearchFieldLogic.cleared()
        #expect(cleared.text.isEmpty)
        #expect(cleared.keepsFocus)
        // The first Escape and the clear button leave the same state.
        #expect(TranscriberSearchFieldLogic.escape(text: "alex") == .clear)
    }

    @Test("A placeholder too long for the field shortens at a word boundary, never mid-word")
    func shortPlaceholderKeepsWholeWords() {
        #expect(TranscriberSearchFieldLogic.shortPlaceholder("Search shortcuts…") == "Search…")
        #expect(TranscriberSearchFieldLogic.shortPlaceholder("Search models…") == "Search…")
        #expect(TranscriberSearchFieldLogic.shortPlaceholder("Find meetings by title") == "Find…")
        #expect(TranscriberSearchFieldLogic.shortPlaceholder("Search") == "Search")
        #expect(TranscriberSearchFieldLogic.shortPlaceholder("") == "")
    }

    @Test("The picker field and the shared chrome keep one type role size at every zoom")
    func pickerFieldFontMatchesSharedField() {
        #expect(TranscriberTextFont.body.size == 14)
        #expect(TranscriberTextFont.callout.size == 13)
        #expect(TranscriberTextFont.body.nativeFont(scale: 1).pointSize == 14)
        #expect(TranscriberTextFont.callout.nativeFont(scale: 1).pointSize == 13)
        #expect(abs(TranscriberTextFont.callout.nativeFont(scale: 1.25).pointSize - 16.25) < 0.01)
        #expect(TranscriberTextFont.body.nativeFont(scale: 1).fontName == AppFonts.regular(14).fontName)
    }

    @Test("Only a boxed form field strokes a focus ring; a search field keeps its resting edge or none")
    func searchChromeDrawsNoFocusRing() {
        #expect(TranscriberFieldStyle.edge(chrome: .bare, isFocused: true, isInvalid: false) == nil)
        let resting = TranscriberFieldStyle.edge(chrome: .search, isFocused: false, isInvalid: false)
        let focused = TranscriberFieldStyle.edge(chrome: .search, isFocused: true, isInvalid: false)
        #expect(focused?.width == 1)
        #expect(focused?.color == resting?.color)
        #expect(TranscriberFieldStyle.edge(chrome: .boxed, isFocused: true, isInvalid: false)?.width == rem(2))
    }

    @Test("Counts read as one match or N matches, and the bar totals the listed items")
    func matchCountLabels() {
        #expect(TranscriberMatchCount.label(1) == "1 match")
        #expect(TranscriberMatchCount.label(50) == "50 matches")
        #expect(TranscriberMatchCount.accessory(3) == .column("3 matches", .matchCount))
        #expect(TranscriberMatchCount.accessory(0) == nil)
        #expect(TranscriberMatchCount.accessory(nil) == nil)
        #expect(TranscriberMatchCount.total([3, 1, 46]) == "50 matches")
        #expect(TranscriberMatchCount.total([Int]()) == nil)
    }

    @Test("Picker keys route to the list through the shared field and a composing input method keeps them")
    func pickerKeysThroughSharedField() {
        var moves: [Int] = []
        var submits = 0
        var escapes = 0
        let coordinator = TranscriberSearchFieldPickerCoordinator(keys: TranscriberSearchFieldKeys(
            onMove: { moves.append($0) }, onSubmit: { submits += 1 }, onEscape: { escapes += 1 }))
        let field = NSTextField()
        let textView = NSTextView()
        #expect(coordinator.control(field, textView: textView, doCommandBy: #selector(NSResponder.moveDown(_:))))
        #expect(coordinator.control(field, textView: textView, doCommandBy: #selector(NSResponder.moveUp(_:))))
        #expect(coordinator.control(field, textView: textView, doCommandBy: #selector(NSResponder.insertNewline(_:))))
        #expect(coordinator.control(field, textView: textView, doCommandBy: #selector(NSResponder.cancelOperation(_:))))
        #expect(moves == [1, -1] && submits == 1 && escapes == 1)

        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 30),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = textView
        defer { window.contentView = nil }
        textView.setMarkedText("ka", selectedRange: NSRange(location: 2, length: 0),
                               replacementRange: NSRange(location: 0, length: 0))
        #expect(textView.hasMarkedText())
        #expect(!coordinator.control(field, textView: textView, doCommandBy: #selector(NSResponder.insertNewline(_:))))
        #expect(moves == [1, -1] && submits == 1 && escapes == 1)
    }

    // MARK: - Rows

    @Test("A global result shows its count before the date, and an uncounted one shows none")
    func globalRowCount() {
        let counted = GlobalSearchRowLogic.row(for: Self.result(.meeting, "1", count: 50), now: Self.morning,
                                               locale: Self.gb, timeZone: Self.utc)
        #expect(counted.accessories == [.column("50 matches", .matchCount), .column("9 Oct")])
        let uncounted = GlobalSearchRowLogic.row(for: Self.result(.meeting, "2", count: nil), now: Self.morning,
                                                 locale: Self.gb, timeZone: Self.utc)
        #expect(uncounted.accessories == [.column("9 Oct")])
    }

    @Test("A meeting row and an activity row end their gray text with the count")
    func listRowCounts() {
        let meeting = MeetingRecord(id: 7, title: "Budget review", startTime: "2025-10-09T09:53:00Z", durationSeconds: 1_500,
                                    rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, status: .completed)
        let accessories = MeetingsListLogic.accessories(for: meeting, folderName: nil, matchCount: 4, locale: Self.gb, timeZone: Self.utc)
        #expect(accessories.first == .column("4 matches", .matchCount))
        #expect(MeetingsListLogic.accessories(for: meeting, folderName: nil, locale: Self.gb, timeZone: Self.utc)
                    .contains(.column("4 matches", .matchCount)) == false)
        let dictation = TimelineEntry.dictation(DictationRecord(id: 1, timestamp: "2025-10-09T09:53:00Z", durationSeconds: 4,
            rawText: "Alex and alex", appContext: "", wordCount: 3, source: "dictation", targetAppName: "Slack"))
        let row = ActivityListLogic.row(for: dictation, showsKind: false, matchCount: 2, locale: Self.gb, timeZone: Self.utc)
        #expect(row.accessories == [.tag("Slack", .neutral)])
        #expect(row.fixedMatchCount == 2)
        #expect(MeetingsListLogic.matchCounts(["meeting:7": .init(count: 4, excerpt: ""), "dictation:1": .init(count: 2, excerpt: "")])
                    == [7: 4])
    }

    // MARK: - Sort

    @Test("Date keeps the search's order in each kind; Matches puts the most matches first and keeps ties in order")
    func sortByMatches() {
        let results = [
            Self.result(.meeting, "a", count: 1), Self.result(.dictation, "d", count: 9),
            Self.result(.meeting, "b", count: 3), Self.result(.meeting, "c", count: 3),
            Self.result(.meeting, "e", count: nil),
        ]
        #expect(GlobalSearchRowLogic.grouped(results, sort: .date).map(\.sourceID) == ["a", "b", "c", "e", "d"])
        #expect(GlobalSearchRowLogic.grouped(results, sort: .matches).map(\.sourceID) == ["b", "c", "a", "e", "d"])
        #expect(GlobalSearchSort.chipTitle(scope: "All kinds", sort: .date) == "All kinds · By date")
        #expect(GlobalSearchSort.chipTitle(scope: "All kinds", sort: .matches) == "All kinds · By matches")
    }

    @Test("Switching the sort reorders the listed results and switching back restores the search's order")
    func presentationSort() async {
        let model = GlobalSearchPresentation()
        let found = [Self.result(.meeting, "a", count: 1), Self.result(.meeting, "b", count: 5)]
        await model.refresh(GlobalSearchRequest(text: "alex"), debounce: false) { _ in found }
        #expect(model.results.map(\.sourceID) == ["a", "b"])
        model.sort = .matches
        #expect(model.results.map(\.sourceID) == ["b", "a"])
        model.sort = .date
        #expect(model.results.map(\.sourceID) == ["a", "b"])
    }

    @Test("Sort by matches chosen while the counts load orders the rows once the counts arrive")
    func matchesSortChosenMidCount() async {
        let model = GlobalSearchPresentation()
        let found = [Self.result(.meeting, "a", count: nil), Self.result(.meeting, "b", count: nil)]
        let counted = [Self.result(.meeting, "a", count: 1), Self.result(.meeting, "b", count: 5)]
        await model.refreshResponse(GlobalSearchRequest(text: "alex"), debounce: false, summarize: { _, _ in
            // The user picks By matches after the date-sorted page shows and before its counts land.
            await MainActor.run { model.sort = .matches }
            return counted
        }) { _ in .init(results: found) }
        #expect(model.results.map(\.sourceID) == ["b", "a"])
        #expect(model.results.map(\.matchCount) == [5, 1])
    }

    @Test("A person row shows how many meetings they are in")
    func peopleMeetingCounts() async {
        let model = GlobalSearchPresentation()
        let alex = MeetingParticipantDraft(participantIdentifier: "p1", displayName: "Alex Stone", personID: "p1")
        await model.refreshPeopleCounted(debounce: false) { [MeetingPersonSearchHit(person: alex, meetingCount: 3)] }
        #expect(model.people == [alex])
        #expect(model.peopleMeetingCounts == ["p1": 3])
        #expect(GlobalSearchRowLogic.meetingCountLabel(1) == "1 meeting")
        #expect(GlobalSearchRowLogic.meetingCountLabel(3) == "3 meetings")
    }

    // MARK: - Transition

    @Test("The panel fades in 120 to 150 ms with no movement, and Reduce Motion shows it at once")
    func transitionSettings() {
        #expect((0.12...0.15).contains(GlobalSearchTransition.duration))
        #expect(GlobalSearchTransition.animation(reduceMotion: true) == nil)
        #expect(GlobalSearchTransition.animation(reduceMotion: false) == .easeOut(duration: GlobalSearchTransition.duration))
    }

    @Test("Screens under a floating panel leave their keys to it")
    func keyMonitorsStandAside() {
        var environment = EnvironmentValues()
        #expect(environment.transcriberKeyMonitorsSuspended == false)
        environment.transcriberKeyMonitorsSuspended = true
        #expect(environment.transcriberKeyMonitorsSuspended)
    }

    // MARK: - Store counts

    @Test("An activity search counts each listed entry in the same pass, and a person search counts their meetings")
    func storeCounts() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-search-bar-\(UUID().uuidString).db")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        let start = Date(timeIntervalSince1970: 1_760_000_000)
        let first = try store.insertDictation(text: "Alex asked Alex twice", durationSeconds: 3, startedAt: start, endedAt: start)
        let second = try store.insertDictation(text: "Ask alex once", durationSeconds: 3, startedAt: start.addingTimeInterval(60),
                                               endedAt: start.addingTimeInterval(63))
        _ = try store.insertDictation(text: "Nothing here", durationSeconds: 3, startedAt: start.addingTimeInterval(120),
                                      endedAt: start.addingTimeInterval(123))
        let page = try store.timelineSearch(searchText: "alex", activity: "Dictations")
        #expect(page.entries.count == 2)
        #expect(page.matchCounts == ["dictation:\(first)": 2, "dictation:\(second)": 1])
        // The first count builds the index once, so later counts can read it without a write lock.
        #expect(try GlobalSearchIndex(databaseURL: url, readOnly: true).isInstalled)
        // Counts are the index's word matches, as in global search: "whether" holds "the" but
        // does not match it.
        let vendor = try store.insertDictation(text: "Check whether the vendor contract renews at the end",
                                               durationSeconds: 3, startedAt: start.addingTimeInterval(180),
                                               endedAt: start.addingTimeInterval(183))
        #expect(try store.timelineSearch(searchText: "the", activity: "Dictations").matchCounts["dictation:\(vendor)"] == 2)
        #expect(try store.timelineSearch(activity: "Dictations").matchCounts.isEmpty)

        for index in 0..<2 {
            let meeting = try store.insertMeeting(title: "Sync \(index)", calendarEventID: nil, startTime: start, endTime: start,
                                                  rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
            try store.attachMeetingParticipant(meetingID: meeting, participant: MeetingParticipantDraft(
                participantIdentifier: "contact:alex", displayName: "Alex Stone", emailAddress: nil))
        }
        let hits = try store.searchMeetingPeopleWithMeetingCounts(query: "Alex")
        #expect(hits.map(\.meetingCount) == [2])
        #expect(try store.searchMeetingPeople(query: "Alex").map(\.displayName) == ["Alex Stone"])
    }
}
