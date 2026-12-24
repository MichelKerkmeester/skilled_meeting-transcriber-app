// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Presentation Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

@Suite("Global search presentation")
struct GlobalSearchPresentationTests {
    @Test("Person pagination restarts when previously displayed associations change")
    @MainActor func personPageRevision() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("people-pages-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        let person = MeetingParticipantDraft(participantIdentifier: "contact:alice", displayName: "Alice")
        for n in 0..<102 {
            let date = Date().addingTimeInterval(Double(-n - 10))
            let id = try store.insertMeeting(title: "Meeting", calendarEventID: nil, startTime: date,
                endTime: date, rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
            try store.attachMeetingParticipant(meetingID: id, participant: person)
        }
        let worker = GlobalSearchWorker(databaseURL: url)
        let model = GlobalSearchPresentation()
        let request = GlobalSearchRequest(person: person)
        await model.refresh(request, using: worker, debounce: false)
        #expect(model.results.count == 100 && model.hasMore)
        let first = try #require(model.results.first)
        let removed = try #require(Int64(first.sourceID))
        try store.removeMeetingParticipant(meetingID: removed, participantIdentifier: person.participantIdentifier)
        await model.loadMore(request, using: worker)
        #expect(model.results.count == 100 && model.hasMore)
        #expect(!model.results.contains { $0.sourceID == String(removed) })
        await model.loadMore(request, using: worker)
        #expect(model.results.count == 101 && !model.hasMore)
        #expect(Set(model.results.map(\.id)).count == 101)
    }
    @Test("Sort by matches shows the page once, in order, and counts never move a listed row")
    @MainActor func countsDoNotReorder() async {
        let rows = ["1", "2", "3"].map {
            GlobalSearchResult(kind: .meeting, sourceID: $0, date: Date(), title: "Meeting \($0)", excerpt: "",
                               appName: "", bundleID: "", mediaAvailable: false)
        }
        let counts = ["meeting:1": 1, "meeting:2": 5, "meeting:3": 3]
        let summarize: GlobalSearchPresentation.Summarize = { page, _ in
            page.map { row in var row = row; row.matchCount = counts[row.id]; return row }
        }
        let request = GlobalSearchRequest(text: "alex")

        let sorted = GlobalSearchPresentation()
        sorted.sort = .matches
        await sorted.refreshResponse(request, debounce: false, summarize: summarize) { _ in .init(results: rows) }
        #expect(sorted.results.map(\.sourceID) == ["2", "3", "1"])
        #expect(sorted.selection == "meeting:2")

        let dated = GlobalSearchPresentation()
        await dated.refreshResponse(request, debounce: false, summarize: summarize) { _ in .init(results: rows) }
        #expect(dated.results.map(\.sourceID) == ["1", "2", "3"])
        #expect(dated.results.map(\.matchCount) == [1, 5, 3])
        dated.sort = .matches
        #expect(dated.results.map(\.sourceID) == ["2", "3", "1"])
    }

    @Test("People results support keyboard selection and reject stale searches")
    @MainActor func peopleSearch() async {
        let model = GlobalSearchPresentation()
        let alice = MeetingParticipantDraft(participantIdentifier: "contact:alice", displayName: "Alice")
        let bob = MeetingParticipantDraft(participantIdentifier: "contact:bob", displayName: "Bob")
        await model.refreshPeople(debounce: false) { [alice, bob] }
        #expect(model.people == [alice, bob])
        #expect(model.selection == alice.participantIdentifier)
        model.move(1)
        #expect(model.selection == bob.participantIdentifier)
        let started = AsyncStream<Void>.makeStream()
        let old = Task { @MainActor in
            await model.refreshPeople(debounce: false) {
                started.continuation.yield(())
                try await Task.sleep(for: .milliseconds(80))
                return [alice]
            }
        }
        var iterator = started.stream.makeAsyncIterator()
        await iterator.next()
        await model.refreshPeople(debounce: false) { [bob] }
        await old.value
        #expect(model.people == [bob])
    }
    @Test("Preview distinguishes temporary failures from deletion and recovers without losing selection")
    @MainActor func previewRecovery() async {
        let preview = GlobalSearchPreview()
        let source = GlobalSearchResult(kind: .dictation, sourceID: "1", date: Date(), title: "Title", excerpt: "Text", appName: "", bundleID: "", mediaAvailable: false)
        preview.show("Original", source: source)
        #expect(await preview.refresh { _ in throw CocoaError(.fileReadUnknown) } == false)
        #expect(preview.text == "Original")
        #expect(preview.source == source)
        #expect(preview.error == "Preview couldn’t refresh. Retrying…")
        #expect(await preview.refresh { _ in .text("Updated") })
        #expect(preview.text == "Updated")
        #expect(preview.error == nil)
        #expect(await preview.refresh { _ in nil })
        #expect(preview.text == nil)
        #expect(preview.source == nil)
        #expect(preview.error == "This item is no longer available.")
        preview.show("Reopened", source: source)
        _ = await preview.refresh { _ in
            // User navigated away before the async read completed.
            preview.clear()
            return .text("Late")
        }
        #expect(preview.text == nil)
        #expect(preview.error == nil)
    }

    @Test("Partial results remain selectable and recovery clears the availability notice")
    @MainActor func partialSearchPresentation() async {
        let model = GlobalSearchPresentation()
        let hit = GlobalSearchResult(kind: .meeting, sourceID: "1", date: Date(), title: "Meeting", excerpt: "Text", appName: "", bundleID: "", mediaAvailable: false)
        let request = GlobalSearchRequest(text: "text")
        await model.refreshResponse(request, debounce: false) { _ in
            .init(results: [hit], unavailableKinds: [.chat])
        }
        #expect(model.results == [hit] && model.selection == hit.id)
        #expect(model.error == nil && model.availabilityMessage != nil)
        await model.refreshResponse(request, debounce: false) { _ in .init(results: [hit]) }
        #expect(model.selection == hit.id && model.availabilityMessage == nil)
        await model.refreshResponse(request, debounce: false) { _ in .init(unavailableKinds: [.meeting]) }
        #expect(model.results.isEmpty && model.error == nil)
        #expect(model.unavailableKinds == [.meeting])
        await model.refreshResponse(.init(), debounce: false) { _ in .init() }
        #expect(model.unavailableKinds.isEmpty)
    }

    @Test("Filters preserve typed text and apply calendar-day and source scope")
    func filters() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 19800)!
        let now = Date(timeIntervalSince1970: 1_794_000_000)
        let request = GlobalSearchRequest(text: "two words ", kind: .command, app: " Editor ", period: .today)
        let query = request.query(now: now, calendar: calendar)
        #expect(query.text == "two words ")
        #expect(query.kinds == [.command])
        #expect(query.app == "Editor")
        #expect(query.from == calendar.startOfDay(for: now))
        #expect(query.until == now)
        #expect(query.limit == 100)
        #expect(GlobalSearchRequest().query().kinds == Set(GlobalSearchKind.allCases))
    }

    @Test("A superseded query cannot publish an error over the current results")
    @MainActor func supersededQuery() async {
        let model = GlobalSearchPresentation()
        let started = AsyncStream<Void>.makeStream()
        let slow = Task { @MainActor in
            await model.refresh(.init(text: "old"), debounce: false) { _ in
                started.continuation.yield(())
                try await Task.sleep(for: .milliseconds(80))
                throw CocoaError(.fileReadUnknown)
            }
        }
        var iterator = started.stream.makeAsyncIterator()
        await iterator.next()
        await model.refresh(.init(text: "new"), debounce: false) { _ in [] }
        await slow.value
        #expect(model.error == nil)
        #expect(!model.isLoading)
    }

    @Test("Live refresh keeps keyboard selection and clamps navigation at either end")
    @MainActor func stableSelection() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("search-selection-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        for title in ["Orchid one", "Orchid two"] {
            _ = try store.insertMeeting(title: title, calendarEventID: nil,
                startTime: Date().addingTimeInterval(-60), endTime: Date(),
                rawTranscript: "Notes", formattedNotes: "Notes", micAudioPath: nil, systemAudioPath: nil)
        }
        let worker = GlobalSearchWorker(databaseURL: url)
        let model = GlobalSearchPresentation()
        let request = GlobalSearchRequest(text: "orchid")
        await model.refresh(request, using: worker, debounce: false)
        #expect(model.results.count == 2)
        model.move(100)
        let selected = try #require(model.selection)
        #expect(selected == model.results.last?.id)
        _ = try store.insertMeeting(title: "Orchid new", calendarEventID: nil,
            startTime: Date().addingTimeInterval(-10), endTime: Date(),
            rawTranscript: "Notes", formattedNotes: "Notes", micAudioPath: nil, systemAudioPath: nil)
        await model.refresh(request, using: worker, debounce: false)
        #expect(model.results.count == 3)
        #expect(model.selection == selected)
        model.move(-100)
        #expect(model.selection == model.results.first?.id)
    }

    /// Guards a list that blanks on every keystroke, and Return opening a row that answers the
    /// words typed before.
    @Test("Typing keeps the listed rows until the next answer, and another kind drops them")
    @MainActor func rowsStayWhileLoading() async {
        let model = GlobalSearchPresentation()
        let first = GlobalSearchResult(kind: .meeting, sourceID: "1", date: Date(), title: "Orchid", excerpt: "", appName: "", bundleID: "", mediaAvailable: false)
        await model.refreshResponse(.init(text: "orc"), debounce: true) { _ in .init(results: [first]) }
        #expect(model.results == [first] && !model.answersEarlierQuery)
        await model.refreshResponse(.init(text: "orch"), debounce: true) { _ in
            await MainActor.run {
                #expect(model.results == [first])
                #expect(model.answersEarlierQuery)
            }
            return .init()
        }
        #expect(model.results.isEmpty && !model.answersEarlierQuery)
        await model.refreshResponse(.init(text: "orc"), debounce: true) { _ in .init(results: [first]) }
        await model.refreshResponse(.init(text: "orc", kind: .chat), debounce: true) { _ in
            await MainActor.run { #expect(model.results.isEmpty && !model.answersEarlierQuery) }
            return .init()
        }
    }

    /// Guards Return opening the row an earlier query selected, after more words moved the best hit.
    @Test("A typed answer selects its best hit, and a live refresh keeps the choice")
    @MainActor func typedAnswerSelectsTheBestHit() async {
        let model = GlobalSearchPresentation()
        let first = GlobalSearchResult(kind: .meeting, sourceID: "a", date: Date(), title: "Orchid", excerpt: "", appName: "", bundleID: "", mediaAvailable: false)
        let second = GlobalSearchResult(kind: .meeting, sourceID: "b", date: Date(), title: "Orchid budget", excerpt: "", appName: "", bundleID: "", mediaAvailable: false)
        await model.refreshResponse(.init(text: "orchid"), debounce: true) { _ in .init(results: [first]) }
        #expect(model.selection == first.id && model.typedAnswers == 1)
        await model.refreshResponse(.init(text: "orchid budget"), debounce: true) { _ in .init(results: [second, first]) }
        #expect(model.selection == second.id && model.typedAnswers == 2)
        model.move(1)
        await model.refreshResponse(.init(text: "orchid budget"), debounce: false) { _ in .init(results: [second, first]) }
        #expect(model.selection == first.id && model.typedAnswers == 2)
    }

    /// The same fault in the People list.
    @Test("A typed People answer selects its first match, and a live refresh keeps the choice")
    @MainActor func typedPeopleAnswerSelectsTheFirstMatch() async {
        let model = GlobalSearchPresentation()
        let alice = MeetingParticipantDraft(participantIdentifier: "contact:alice", displayName: "Alice")
        let bob = MeetingParticipantDraft(participantIdentifier: "contact:bob", displayName: "Bob")
        await model.refreshPeople(debounce: true) { [alice] }
        #expect(model.selection == alice.participantIdentifier && model.typedAnswers == 1)
        await model.refreshPeople(debounce: true) { [bob, alice] }
        #expect(model.selection == bob.participantIdentifier && model.typedAnswers == 2)
        model.move(1)
        await model.refreshPeople(debounce: false) { [bob, alice] }
        #expect(model.selection == alice.participantIdentifier && model.typedAnswers == 2)
    }

    @Test("Blank search clears selection and does not query a store")
    @MainActor func emptyQuery() async {
        let model = GlobalSearchPresentation()
        model.selection = "old"
        await model.refresh(.init(text: "  \n"), debounce: false) { _ in
            Issue.record("Blank queries must not reach the store")
            return []
        }
        #expect(model.results.isEmpty)
        #expect(model.selection == nil)
        #expect(!model.isLoading)
        model.move(1)
        #expect(model.selection == nil)
    }

    @Test("The panel reads All history until the first search completes")
    @MainActor func allHistoryUntilFirstSearch() async {
        let model = GlobalSearchPresentation()
        #expect(!model.hasCompletedSearch)
        #expect(GlobalSearchRowLogic.countLine(count: 0, showsPeopleList: false, hasPerson: false, hasMore: false,
                                               hasCompleted: model.hasCompletedSearch) == "All history")
        await model.refresh(.init(text: "orchid"), debounce: false) { _ in [] }
        #expect(model.hasCompletedSearch)
        #expect(GlobalSearchRowLogic.countLine(count: 0, showsPeopleList: false, hasPerson: false, hasMore: false,
                                               hasCompleted: model.hasCompletedSearch) == "0 results")
        await model.refresh(.init(text: " "), debounce: false) { _ in [] }
        #expect(!model.hasCompletedSearch)
    }

    /// Guards a foot that says 0 results under an error, and one that counts the rows before.
    @Test("A count is settled only while its rows answer what is typed")
    @MainActor func countsSettle() async {
        struct Failure: Error {}
        let model = GlobalSearchPresentation()
        #expect(model.isSettled)
        let hit = GlobalSearchResult(kind: .meeting, sourceID: "a", date: Date(), title: "A", excerpt: "",
                                     appName: "", bundleID: "", mediaAvailable: false)
        await model.refresh(.init(text: "orchid"), debounce: false) { _ in [hit] }
        #expect(model.isSettled)
        model.isLoading = true
        #expect(model.isSettled, "a live refresh of the same rows keeps the count")
        model.isLoading = false
        await model.refresh(.init(text: "orchids"), debounce: false) { _ in throw Failure() }
        #expect(model.error == "Search couldn’t load.")
        #expect(!model.isSettled)
        model.draw(GlobalSearchRenderState(results: [hit], isLoading: true))
        #expect(!model.isSettled, "old rows under a running search")
    }

    @Test("Selection follows the record ID when results reorder by sort")
    @MainActor func selectionFollowsRecordID() async {
        let model = GlobalSearchPresentation()
        let first = GlobalSearchResult(kind: .meeting, sourceID: "a", date: Date(), title: "A", excerpt: "",
                                       appName: "", bundleID: "", mediaAvailable: false)
        var second = GlobalSearchResult(kind: .meeting, sourceID: "b", date: Date(), title: "B", excerpt: "",
                                        appName: "", bundleID: "", mediaAvailable: false)
        second.matchCount = 3
        var countedFirst = first; countedFirst.matchCount = 1
        await model.refreshResponse(.init(text: "x"), debounce: false, summarize: { page, _ in
            page.map { $0.id == "a" ? countedFirst : second }
        }) { _ in .init(results: [first, second]) }
        model.selection = model.results.first?.id
        model.sort = .matches
        #expect(model.results.map(\.id) == ["meeting:b", "meeting:a"])
        #expect(model.selection == "meeting:a")
        model.sort = .date
        #expect(model.results.map(\.id) == ["meeting:a", "meeting:b"])
        #expect(model.selection == "meeting:a")
    }

    @Test("The overlay keeps keys in the foreground and restores the responder and meeting selection")
    @MainActor func overlayFocusAndSelection() {
        // The screens beneath a presented panel read the suspension environment and stand aside.
        var environment = EnvironmentValues()
        #expect(!environment.transcriberKeyMonitorsSuspended)
        environment.transcriberKeyMonitorsSuspended = true
        #expect(!TranscriberKeyMonitor.isActive(true, suspended: environment.transcriberKeyMonitorsSuspended))
        // Command-K belongs to the foreground panel's key logic.
        #expect(GlobalSearchKeyLogic.outcome(for: .shortcut(GlobalSearchShortcuts.actions)) == .toggleActions)
        // Dismissal returns the keyboard to the plain view that held it.
        let view = NSView()
        #expect(GlobalSearchFocusReturn.returnTarget(for: view) === view)
        #expect(GlobalSearchFocusReturn.returnTarget(for: nil) == nil)
        // Presenting and dismissing the panel leaves the meeting selection alone.
        let state = AppState()
        state.selectedMeetingID = 42
        state.globalSearchPresented = true
        state.globalSearchPresented = false
        #expect(state.selectedMeetingID == 42)
    }
}
