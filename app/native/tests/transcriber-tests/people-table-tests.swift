// ───────────────────────────────────────────────────────────────
// MODULE: People Table Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

// MARK: - 1. TABLE
@Suite("People table")
struct PeopleTableTests {
    private let utc = TimeZone(identifier: "UTC")!
    private let gb = Locale(identifier: "en_GB")
    private let now = Date(timeIntervalSince1970: 1_765_447_200)

    private func person(_ id: String, _ name: String, email: String? = nil, source: MeetingPersonSource = .local,
                        meetings: Int = 1, samples: Int = 1, daysAgo: Double = 0,
                        contacts: Bool = false) -> PersonWithVoice {
        PersonWithVoice(personID: id, displayName: name, sampleCount: samples,
                        lastHeardAt: now.addingTimeInterval(-daysAgo * 86_400), meetingCount: meetings,
                        namedByContacts: contacts, email: email, source: source)
    }

    private var people: [PersonWithVoice] {
        [
            person("a", "Avery Quinn", email: "avery@example.com", source: .contacts, meetings: 3, samples: 2, daysAgo: 5),
            person("b", "jordan Vale", email: nil, source: .calendar, meetings: 9, samples: 1, daysAgo: 1),
            person("c", "Émile Stone", email: "emile@example.com", source: .local, meetings: 1, samples: 4, daysAgo: 30),
        ]
    }

    private func ids(_ sort: PeopleSort) -> [String] {
        PeopleTable.sorted(people, by: sort).map(\.personID)
    }

    @Test("Every column sorts both ways, names without case or accents")
    func everyColumnSorts() {
        #expect(ids(PeopleSort(key: .name, ascending: true)) == ["a", "c", "b"])
        #expect(ids(PeopleSort(key: .name, ascending: false)) == ["b", "c", "a"])
        #expect(ids(PeopleSort(key: .source, ascending: true)) == ["a", "b", "c"])
        #expect(ids(PeopleSort(key: .source, ascending: false)) == ["c", "b", "a"])
        #expect(ids(PeopleSort(key: .meetings, ascending: false)) == ["b", "a", "c"])
        #expect(ids(PeopleSort(key: .meetings, ascending: true)) == ["c", "a", "b"])
        #expect(ids(PeopleSort(key: .lastMet, ascending: false)) == ["b", "a", "c"])
        #expect(ids(PeopleSort(key: .lastMet, ascending: true)) == ["c", "a", "b"])
        #expect(ids(PeopleSort(key: .voice, ascending: false)) == ["c", "a", "b"])
    }

    @Test("An empty email sorts last in both directions, and ties fall back to the name")
    func emailsAndTies() {
        #expect(ids(PeopleSort(key: .email, ascending: true)) == ["a", "c", "b"])
        #expect(ids(PeopleSort(key: .email, ascending: false)) == ["c", "a", "b"])
        let tied = [person("z", "Zed", meetings: 2), person("y", "Abe", meetings: 2)]
        #expect(PeopleTable.sorted(tied, by: PeopleSort(key: .meetings, ascending: false)).map(\.personID) == ["y", "z"])
    }

    @Test("Unnamed voices stay pinned above the people whatever the sort")
    func unnamedStayPinned() {
        let voice = UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: "Planning", speakerLabel: "Speaker 3", createdAt: now)
        let filtered = PeopleListLogic.sections(people: people, unnamed: [voice], query: "", scope: .everyone)
        let sections = PeopleTable.sections(filtered, sort: PeopleSort(key: .meetings, ascending: false))
        #expect(PeopleListLogic.order(sections) == ["voice:3", "person:b", "person:a", "person:c"])
        #expect(sections.map(PeopleTable.groupTitle) == ["Needs a name", "Voices"])
    }

    @Test("A header click sorts by its column and a second click reverses it, numbers and dates from the top")
    func headerClicks() {
        #expect(PeopleSort(key: .meetings, ascending: false).announcement == "Sort: Meetings, High to low")
        let columns = Dictionary(uniqueKeysWithValues: PeopleTable.columns.map { ($0.key, $0) })
        let name = TranscriberInlineTableLayout.headerClick(columns[.name]!, activeKey: .name, ascending: true)
        #expect(name.key == .name && !name.ascending)
        let meetings = TranscriberInlineTableLayout.headerClick(columns[.meetings]!, activeKey: .name, ascending: true)
        #expect(meetings.key == .meetings && !meetings.ascending)
        let lastMet = TranscriberInlineTableLayout.headerClick(columns[.lastMet]!, activeKey: .name, ascending: true)
        #expect(lastMet.key == .lastMet && !lastMet.ascending)
        let email = TranscriberInlineTableLayout.headerClick(columns[.email]!, activeKey: .lastMet, ascending: false)
        #expect(email.key == .email && email.ascending)
    }

    @Test("The sort is kept per page, and a stored column the page no longer has falls back to the name")
    func sortMemory() throws {
        let suite = "people-table-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let memory = TranscriberTableSortMemory(page: "people", defaults: defaults)
        #expect(PeopleSort.load(memory) == .standard)
        PeopleSort(key: .lastMet, ascending: false).save(memory)
        #expect(PeopleSort.load(memory) == PeopleSort(key: .lastMet, ascending: false))
        defaults.set("retired", forKey: "transcriber.tableSort.people.key")
        #expect(PeopleSort.load(memory) == .standard)
        // Another page keeps its own sort.
        #expect(TranscriberTableSortMemory(page: "dictionary", defaults: defaults)
            .load(fallback: PeopleSortKey.voice, fallbackAscending: true).key == .voice)
    }

    @Test("A name edit saves trimmed changed text, refuses an empty name and reverts on Escape")
    func commitAndRevert() {
        let cell = PeopleCell(row: "b", column: .name)
        var edit = TranscriberInlineEdit(cell: cell, original: "Jordan Vale")
        #expect(edit.commit(allowsEmpty: false) == .unchanged)
        edit.text = "  Jordan Vale-Ortega "
        #expect(edit.commit(allowsEmpty: false) == .save("Jordan Vale-Ortega"))
        #expect(edit.escape == .revert)
        let reverted = edit.reverted()
        #expect(reverted.text == "Jordan Vale")
        #expect(reverted.escape == .leave)
        edit.text = "   "
        #expect(edit.commit(allowsEmpty: false) == .refuse)
    }

    @Test("Return edits a name or opens an unnamed voice's meeting, Space plays, and the arrows fold a person")
    func keys() {
        func outcome(_ command: TranscriberListCommand, focused: Bool = false, selected: PeopleTable.SelectedRow = .person,
                     query: Bool = false) -> PeopleTable.Outcome {
            PeopleTable.outcome(for: command, cellFocused: focused, selected: selected, hasQuery: query, hasRows: true)
        }
        #expect(outcome(.activate) == .edit)
        #expect(outcome(.activate, selected: .voice) == .openVoiceMeeting)
        #expect(outcome(.activate, selected: .none) == .ignore)
        #expect(outcome(.shortcut(PeopleShortcuts.play)) == .play)
        #expect(outcome(.shortcut(PeopleShortcuts.play), selected: .voice) == .play)
        #expect(outcome(.shortcut(PeopleShortcuts.play), selected: .none) == .ignore)
        #expect(outcome(.shortcut(.rightArrow)) == .fold(open: true))
        #expect(outcome(.shortcut(.leftArrow)) == .fold(open: false))
        #expect(outcome(.shortcut(.rightArrow), selected: .voice) == .ignore)
        #expect(outcome(.moveDown) == .moveDown)
        #expect(outcome(.escape, query: true) == .clearQuery)
        #expect(outcome(.escape) == .ignore)
        #expect(outcome(.shortcut(PeopleShortcuts.rename)) == .action(PeopleShortcuts.rename))
        // While the name holds the keyboard, Return saves, Escape reverts and every other key types.
        #expect(outcome(.activate, focused: true) == .commitCell)
        #expect(outcome(.escape, focused: true) == .escapeCell)
        #expect(outcome(.shortcut(PeopleShortcuts.play), focused: true) == .ignore)
        #expect(outcome(.moveDown, focused: true) == .ignore)
        #expect(outcome(.shortcut(PeopleShortcuts.actions), focused: true) == .toggleActions)
    }

    @Test("Space and the side arrows belong to the table only while the search is empty and no name is edited")
    func bareKeys() {
        #expect(PeopleTable.playbackHint(available: true, playing: false, query: "", editing: false) == "Play")
        #expect(PeopleTable.playbackHint(available: true, playing: true, query: "", editing: false) == "Stop")
        #expect(PeopleTable.playbackHint(available: true, playing: true, query: "a", editing: false) == nil)
        #expect(PeopleTable.playbackHint(available: true, playing: false, query: "", editing: true) == nil)
        #expect(PeopleTable.playbackHint(available: false, playing: false, query: "", editing: false) == nil)
        #expect(PeopleTable.takesBareKeys(query: "", cellFocused: false))
        #expect(!PeopleTable.takesBareKeys(query: "avery", cellFocused: false))
        #expect(!PeopleTable.takesBareKeys(query: "", cellFocused: true))
        #expect(PeopleShortcuts.play.label == "Space")
    }

    @Test("Tab walks a person's name then email, row by row, and leaves the table past either end")
    func tabWalksNames() {
        let rows = ["a", "b", "c"]
        #expect(PeopleTable.editableColumns == [.name, .email])
        let next = TranscriberInlineTableFocus.next(from: PeopleCell(row: "a", column: .name), rows: rows,
                                               columns: PeopleTable.editableColumns)
        #expect(next == PeopleCell(row: "a", column: .email))
        #expect(TranscriberInlineTableFocus.next(from: PeopleCell(row: "a", column: .email), rows: rows,
                                            columns: PeopleTable.editableColumns) == PeopleCell(row: "b", column: .name))
        #expect(TranscriberInlineTableFocus.next(from: PeopleCell(row: "a", column: .name), rows: rows,
                                            columns: PeopleTable.editableColumns, backwards: true) == nil)
        #expect(TranscriberInlineTableFocus.next(from: PeopleCell(row: "c", column: .email), rows: rows,
                                            columns: PeopleTable.editableColumns) == nil)
    }

    @Test("A narrow window drops Source, Email, Last met and Meetings in turn, and keeps the name and the voice")
    func narrowWindowKeepsNameAndVoice() {
        let wide = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 900)
        #expect(wide.columns.map(\.key) == PeopleSortKey.allCases)
        let middle = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 650)
        #expect(!middle.shows(.source) && middle.shows(.email))
        let narrow = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 470)
        #expect(narrow.columns.map(\.key) == [.name, .meetings, .voice])
        let minimum = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 312)
        #expect(minimum.columns.map(\.key) == [.name, .voice])
        // At 200 percent the same columns give way at the same unzoomed width.
        let zoomed = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 1300, scale: 2)
        #expect(zoomed.columns.map(\.key) == middle.columns.map(\.key))
    }

    @Test("A search finds a person by email as well as by name")
    func searchFindsEmail() {
        let sections = PeopleListLogic.sections(people: people, unnamed: [], query: "emile@", scope: .everyone)
        #expect(PeopleListLogic.order(sections) == ["person:c"])
    }

    @Test("The cells, the bar and the folded meetings speak in plain words")
    func words() {
        #expect(PeopleTable.sourceLabel(.contacts) == "Contacts")
        #expect(PeopleTable.sourceLabel(.calendar) == "Calendar")
        #expect(PeopleTable.sourceLabel(.local) == "Local")
        #expect(PeopleTable.voiceLabel(0) == "No voice yet")
        #expect(PeopleTable.voiceLabel(1) == "1 sample")
        #expect(PeopleTable.voiceLabel(3) == "3 samples")
        #expect(PeopleTable.lastMetLabel(now, now: now, locale: gb, timeZone: utc) == "Today")
        #expect(PeopleTable.lastMetLabel(now.addingTimeInterval(-86_400 * 2), now: now, locale: gb, timeZone: utc) == "9 Dec")
        #expect(PeopleTable.lastMetLabel(now.addingTimeInterval(-86_400 * 400), now: now, locale: gb, timeZone: utc) == "6 Nov 2024")
        #expect(PeopleTable.barDetail(people: 6, unnamed: 0) == "6 people")
        #expect(PeopleTable.barDetail(people: 1, unnamed: 1) == "1 person, 1 voice needs a name")
        #expect(PeopleTable.barDetail(people: 6, unnamed: 2) == "6 people, 2 voices need a name")
        let voice = UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: "Planning", speakerLabel: "Speaker 3", createdAt: now)
        #expect(PeopleTable.unnamedTitle(voice) == "Who is Speaker 3?")
        #expect(PeopleTable.moreMeetingsLabel(1) == "1 more meeting")
        #expect(PeopleTable.moreMeetingsLabel(11) == "11 more meetings")
        let meetings = (1...5).map { PersonMeetingRow(id: Int64($0), title: "Meeting \($0)", date: nil) }
        let folded = PeopleTable.foldedMeetings(meetings, total: 16)
        #expect(folded.shown.count == 5 && folded.more == 11)
        #expect(PeopleTable.foldedMeetings(Array(meetings.prefix(2)), total: 2).more == 0)
        let label = PeopleTable.accessibilityLabel(person("a", "Avery Quinn", email: "avery@example.com", source: .contacts,
                                                          meetings: 3, samples: 2, contacts: true), now: now)
        #expect(label.hasPrefix("Avery Quinn, name from Contacts, email avery@example.com, source Contacts, 3 meetings"))
    }
}

// MARK: - 2. STORE READ
@Suite("People facts read", .serialized)
struct PeopleFactsReadTests {
    private let start = Date(timeIntervalSince1970: 1_775_000_000)

    private func makeStore() throws -> DictationStore {
        try makeStore(at: FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-people-facts-\(UUID().uuidString).db"))
    }

    private func makeStore(at url: URL) throws -> DictationStore {
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        return store
    }

    private func attach(_ store: DictationStore, meeting: Int64, identifier: String, name: String, email: String?) throws -> String {
        try store.attachMeetingParticipant(
            meetingID: meeting,
            participant: MeetingParticipantDraft(participantIdentifier: identifier, displayName: name, emailAddress: email)
        )
        return try #require(try store.searchMeetingPeople(query: name).first { $0.displayName == name }?.personID)
    }

    @Test("Each person reads the first email and the strongest source, and the read writes nothing")
    func factsPerPerson() throws {
        let store = try makeStore()
        let meeting = try store.insertMeeting(title: "Planning", calendarEventID: nil, startTime: start,
                                              endTime: start.addingTimeInterval(60), rawTranscript: "",
                                              formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
                                              savedRecordingPath: nil)
        let contact = try attach(store, meeting: meeting, identifier: "contact:fixture-1", name: "Avery Quinn", email: nil)
        let calendar = try attach(store, meeting: meeting, identifier: "email:jordan@example.com", name: "Jordan Vale",
                                  email: "jordan@example.com")
        let local = try attach(store, meeting: meeting, identifier: "manual:fixture-3", name: "Sam Ortega", email: nil)

        let facts = try store.meetingPersonFacts()
        #expect(facts[contact] == MeetingPersonFacts(email: nil, source: .contacts))
        #expect(facts[calendar] == MeetingPersonFacts(email: "jordan@example.com", source: .calendar))
        #expect(facts[local]?.source == .local)
        #expect(facts[local]?.email == nil)
        // Reading twice gives the same answer, so the read changed nothing it reads.
        #expect(try store.meetingPersonFacts() == facts)
    }

    private func meeting(_ store: DictationStore, offset: TimeInterval) throws -> Int64 {
        try store.insertMeeting(title: "Fixture sync", calendarEventID: nil, startTime: start.addingTimeInterval(offset),
                                endTime: start.addingTimeInterval(offset + 60), rawTranscript: "",
                                formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil)
    }

    @Test("A hand-set email persists, shows as Manual and survives a calendar re-sync that brings another address")
    func manualEmailSurvivesCalendarSync() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-people-email-\(UUID().uuidString).db")
        let store = try makeStore(at: url)
        let first = try meeting(store, offset: 0)
        let person = try attach(store, meeting: first, identifier: "manual:fixture-9", name: "Sam Ortega", email: nil)
        #expect(try store.meetingPersonFacts()[person]?.email == nil)

        try store.setManualEmail(personID: person, to: " Sam.Ortega@Example.com ")
        // A fresh store on the same file reads it back, so it is stored, not held in memory.
        let reopened = DictationStore(databaseURL: url)
        #expect(try reopened.meetingPersonFacts()[person]
            == MeetingPersonFacts(email: "sam.ortega@example.com", source: .local, emailIsManual: true))

        // The calendar later invites the same person under its own address, twice over.
        let second = try meeting(store, offset: 3_600)
        let calendarID = "email:sam@calendar.example.com"
        try store.attachCalendarMeetingParticipants(meetingID: second, participants: [
            MeetingParticipantDraft(participantIdentifier: calendarID, displayName: "Sam Ortega",
                                    emailAddress: "sam@calendar.example.com", personID: person),
        ])
        try store.reconcileCalendarMeetingParticipants(meetingID: second, participants: [
            MeetingParticipantDraft(participantIdentifier: calendarID, displayName: "Sam Ortega",
                                    emailAddress: "sam@calendar.example.com", personID: person),
        ])
        let synced = try #require(try store.meetingPersonFacts()[person])
        #expect(synced.email == "sam.ortega@example.com")
        #expect(synced.emailIsManual)

        // Clearing removes only the hand-set address, so the calendar's shows again.
        try store.setManualEmail(personID: person, to: "")
        let cleared = try #require(try store.meetingPersonFacts()[person])
        #expect(cleared.email == "sam@calendar.example.com")
        #expect(!cleared.emailIsManual)
    }

    @Test("A malformed hand-set email is refused and the stored address stays")
    func malformedManualEmailIsRefused() throws {
        let store = try makeStore()
        let first = try meeting(store, offset: 0)
        let person = try attach(store, meeting: first, identifier: "manual:fixture-10", name: "Rae Lind", email: nil)
        try store.setManualEmail(personID: person, to: "rae@example.com")
        #expect(throws: DictationStoreError.invalidPersonEmail) {
            try store.setManualEmail(personID: person, to: "rae at example")
        }
        #expect(throws: DictationStoreError.invalidPersonEmail) {
            try store.setManualEmail(personID: "person:missing", to: "rae@example.com")
        }
        #expect(try store.meetingPersonFacts()[person]?.email == "rae@example.com")
    }

    @Test("A person's newest meeting comes from every route they took part by, not only a voice")
    func lastMeetingStartReadsEveryRoute() throws {
        let store = try makeStore()
        let older = try meeting(store, offset: 0)
        let person = try attach(store, meeting: older, identifier: "manual:fixture-11", name: "Kit Moreno", email: nil)
        let newer = try meeting(store, offset: 86_400 * 3)
        try store.attachMeetingParticipant(meetingID: newer, participant: MeetingParticipantDraft(
            participantIdentifier: "manual:fixture-11", displayName: "Kit Moreno", personID: person))
        let last = try #require(try store.lastMeetingStartByPerson()[person])
        #expect(abs(last.timeIntervalSince(start.addingTimeInterval(86_400 * 3))) < 1)
    }
}

// MARK: - 3. LIBRARY PAGE BEHAVIOR
extension PeopleTableTests {
    @Test("An unnamed voice keeps the meeting title on its own second line at every width and zoom")
    func unnamedVoiceKeepsMeetingTitle() {
        let voice = UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: "Zorvane quarterly planning",
                                    speakerLabel: "Speaker 3", createdAt: now)
        let narrow = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 312)
        let zoomed = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 1300, scale: 2)
        #expect(narrow.shows(.name) && zoomed.shows(.name))
        let narrowRow = PeopleTable.unnamedVoicePresentation(voice, layout: narrow)
        let zoomedRow = PeopleTable.unnamedVoicePresentation(voice, layout: zoomed)
        #expect(narrowRow.speakerLabel == "Speaker 3")
        #expect(narrowRow.meetingLine == "Zorvane quarterly planning")
        #expect(narrowRow.showsMeetingLine)
        #expect(zoomedRow.speakerLabel == "Speaker 3")
        #expect(zoomedRow.meetingLine == "Zorvane quarterly planning")
        #expect(zoomedRow.showsMeetingLine)
        #expect(PeopleTable.unnamedAccessibilityLabel(voice, now: now).contains("Zorvane quarterly planning"))
    }

    @Test("An unnamed voice keeps Play with its sample and drops decorative bars before its title")
    func unnamedVoiceKeepsPlayAtMinimumWidth() {
        let voice = UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: "Zorvane quarterly planning",
                                    speakerLabel: "Speaker 3", createdAt: now)
        let narrow = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 312)
        let wide = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 900)
        let narrowRow = PeopleTable.unnamedVoicePresentation(voice, layout: narrow)
        let wideRow = PeopleTable.unnamedVoicePresentation(voice, layout: wide)
        #expect(narrow.columns.map(\.key) == [.name, .voice])
        #expect(narrowRow.showsMeetingLine && narrowRow.showsPlay)
        #expect(!narrowRow.showsDecorativeBars)
        #expect(wideRow.showsDecorativeBars)
        #expect(PeopleShortcuts.play.label == "Space")
    }

    @Test("A folded-out meeting date starts at the person's Last met x, measured from the leading edge")
    func foldedMeetingDateAlignsWithLastMet() {
        let wide = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 900)
        #expect(PeopleTable.foldedMeetingDateColumn(layout: wide) == .lastMet)
        let gap = TranscriberInlineTableMetrics.columnGap
        let expected = [PeopleSortKey.name, .email, .source, .meetings]
            .reduce(CGFloat(0)) { $0 + (wide.width($1) ?? 0) + gap }
        #expect(PeopleTable.foldedMeetingDateLeading(layout: wide) == expected)
        // A wider table leaves spare room after the last column. The date must not move with it,
        // because the person row lays its columns out from the leading edge.
        let wider = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 1600)
        let widerExpected = [PeopleSortKey.name, .email, .source, .meetings]
            .reduce(CGFloat(0)) { $0 + (wider.width($1) ?? 0) + gap }
        #expect(PeopleTable.foldedMeetingDateLeading(layout: wider) == widerExpected)
        let narrow = TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: 312)
        #expect(PeopleTable.foldedMeetingDateColumn(layout: narrow) == nil)
        #expect(PeopleTable.foldedMeetingDateLeading(layout: narrow) == nil)
    }

    @Test("Meetings right-aligns, and Meetings and Voice keep one width whatever the rows hold")
    func countColumnsKeepFixedWidths() {
        #expect(PeopleTable.columns.first { $0.key == .meetings }?.alignsTrailing == true)
        #expect(PeopleTable.columns.filter(\.alignsTrailing).map(\.key) == [.meetings])
        let few = PeopleTable.measuredWidths(for: [.person(person("a", "Avery Quinn", meetings: 3, samples: 1))])
        let many = PeopleTable.measuredWidths(for: [.person(person("a", "Avery Quinn", meetings: 105, samples: 3)),
                                                    .person(person("b", "Jordan Vale", meetings: 31, samples: 12))])
        #expect(few[.meetings] == many[.meetings])
        #expect(few[.voice] == many[.voice])
    }

    @Test("The row layout leaves the always-visible scroller out of the table width")
    func tableWidthLeavesTheScroller() {
        let overlay = PeopleTable.tableWidth(scrollWidth: 800, margins: 12, scrollerStyle: .overlay)
        let legacy = PeopleTable.tableWidth(scrollWidth: 800, margins: 12, scrollerStyle: .legacy)
        #expect(overlay == 788)
        #expect(legacy == 788 - NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy))
        #expect(PeopleTable.tableWidth(scrollWidth: 4, margins: 12, scrollerStyle: .overlay) == 0)
    }

    @Test("Last met is the newest of the last voice and the newest meeting the person folds out")
    func lastMetFollowsTheNewestMeeting() {
        var invited = person("a", "Avery Quinn", daysAgo: 60)
        #expect(invited.lastMetAt == invited.lastHeardAt)
        invited.lastMeetingAt = now.addingTimeInterval(-2 * 86_400)
        #expect(invited.lastMetAt == now.addingTimeInterval(-2 * 86_400))
        var heardLater = person("b", "Jordan Vale", daysAgo: 1)
        heardLater.lastMeetingAt = now.addingTimeInterval(-9 * 86_400)
        #expect(heardLater.lastMetAt == heardLater.lastHeardAt)
        #expect(PeopleTable.sorted([heardLater, invited], by: PeopleSort(key: .lastMet, ascending: false))
            .map(\.personID) == ["b", "a"])
    }

    @Test("The show-more action names the next step and folds out twenty more each press")
    func showMoreFoldsOutMore() {
        let rows = (1...30).map { PersonMeetingRow(id: Int64($0), title: "Fixture \($0)", date: nil) }
        let first = PeopleTable.foldedMeetings(rows, total: 105)
        #expect(first.shown.count == 5 && first.more == 100)
        #expect(PeopleTable.showMoreLabel(remaining: first.more) == "Show 20 more")
        let next = PeopleTable.nextFoldedLimit(current: PeopleTable.foldedMeetingLimit)
        #expect(next == 25)
        let second = PeopleTable.foldedMeetings(rows, total: 105, limit: next)
        #expect(second.shown.count == 25 && second.more == 80)
        #expect(PeopleTable.showMoreLabel(remaining: 3) == "Show 3 more")
    }

    @Test("A typed email saves lowercased, clears when emptied and refuses a malformed address inline")
    func emailCommitRules() {
        #expect(PeopleTable.emailCommit(text: " Avery@Example.com ", original: "") == .save("avery@example.com"))
        #expect(PeopleTable.emailCommit(text: "AVERY@example.com", original: "avery@example.com") == .unchanged)
        #expect(PeopleTable.emailCommit(text: "  ", original: "avery@example.com") == .clear)
        #expect(PeopleTable.emailCommit(text: "avery", original: "") == .invalid(MeetingPersonEmail.formatMessage))
        #expect(PeopleTable.emailCommit(text: "avery@example", original: "") == .invalid(MeetingPersonEmail.formatMessage))
        #expect(PeopleTable.emailCommit(text: "a b@example.com", original: "") == .invalid(MeetingPersonEmail.formatMessage))
        #expect(PeopleTable.emailCommit(text: "a@@example.com", original: "") == .invalid(MeetingPersonEmail.formatMessage))
    }

    @Test("A hand-set email reads Manual in the Source chip and sorts after Calendar")
    func manualEmailSource() {
        var manual = person("a", "Avery Quinn", email: "avery@example.com", source: .local)
        manual.emailIsManual = true
        #expect(PeopleTable.sourceLabel(for: manual) == "Manual")
        #expect(PeopleTable.sourceLabel(for: person("b", "Jordan Vale", source: .calendar)) == "Calendar")
        #expect(PeopleTable.accessibilityLabel(manual, now: now).contains("source Manual"))
        let order = PeopleTable.sorted([person("c", "Local One"), manual, person("d", "Cal One", source: .calendar)],
                                       by: PeopleSort(key: .source, ascending: true)).map(\.personID)
        #expect(order == ["d", "a", "c"])
    }

    @Test("Focus stays on the same person after Save or Cancel")
    func focusStaysOnPersonAfterSaveAndCancel() {
        let row = PeopleListItem.person(person("jordan", "Jordan Vale"))
        #expect(row.id == PeopleListLogic.personItemID("jordan"))
        #expect(PeopleListLogic.effectiveSelection(PeopleListLogic.personItemID("jordan"), order: [row.id]) == row.id)
        #expect(PeopleListLogic.primaryLabel(for: row) == "Rename")
    }
}
