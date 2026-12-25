// ───────────────────────────────────────────────────────────────
// MODULE: People Table Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Observation
import SwiftUI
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
        // The compact form retains the established drop order when full bars would cost a column.
        let columns = PeopleTable.compactColumns
        let wide = TranscriberInlineTableLayout.layout(columns, tableWidth: 900)
        #expect(wide.columns.map(\.key) == PeopleSortKey.allCases)
        let middle = TranscriberInlineTableLayout.layout(columns, tableWidth: 650)
        #expect(!middle.shows(.source) && middle.shows(.email))
        let narrow = TranscriberInlineTableLayout.layout(columns, tableWidth: 470)
        #expect(narrow.columns.map(\.key) == [.name, .meetings, .voice])
        let minimum = TranscriberInlineTableLayout.layout(columns, tableWidth: 312)
        #expect(minimum.columns.map(\.key) == [.name, .voice])
        // At 200 percent the same columns give way at the same unzoomed width.
        let zoomed = TranscriberInlineTableLayout.layout(columns, tableWidth: 1300, scale: 2)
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

    @Test("An unnamed voice's meeting title starts on the line of the names, with no glyph before it")
    func unnamedVoiceTitleHasNoLeadingGlyph() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/people-table.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        #expect(!source.contains("symbol: \"calendar\""))
        #expect(source.contains(".accessibilityLabel(\"Meeting \\(presentation.meetingLine)\")"))
    }

    @Test("An unnamed voice keeps Play with its sample and drops decorative bars before its title")
    func unnamedVoiceKeepsPlayAtMinimumWidth() {
        let voice = UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: "Zorvane quarterly planning",
                                    speakerLabel: "Speaker 3", createdAt: now)
        let factor = TranscriberTheme.zoom.factor
        let items: [PeopleListItem] = [.voice(voice)]
        let narrow = PeopleTable.layout(for: items, tableWidth: 312 * factor, scale: factor)
        let wide = PeopleTable.layout(for: items, tableWidth: 1_600 * factor, scale: factor)
        let narrowRow = PeopleTable.unnamedVoicePresentation(voice, layout: narrow)
        let wideRow = PeopleTable.unnamedVoicePresentation(voice, layout: wide)
        #expect(narrow.columns.map(\.key) == [.name, .voice])
        #expect(narrowRow.showsMeetingLine && narrowRow.showsPlay)
        // The minimum keeps the compact count form rather than squeezing the name for bars.
        #expect(!narrowRow.showsDecorativeBars)
        #expect(wideRow.showsDecorativeBars)
        #expect(PeopleShortcuts.play.label == "Space")
    }

    @Test("The Meetings column leaves before an unnamed voice's meeting title is cut, at any width")
    func meetingsYieldsToTheMeetingTitle() {
        func voice(_ title: String) -> [PeopleListItem] {
            [.voice(UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: title, speakerLabel: "Speaker 3", createdAt: now))]
        }
        let width = 470 * TranscriberTheme.zoom.factor
        let scale = TranscriberTheme.zoom.factor
        let short = PeopleTable.layout(for: voice("Sync"), tableWidth: width, scale: scale)
        let long = PeopleTable.layout(for: voice("Zorvane quarterly planning with every regional partner"),
                                      tableWidth: width, scale: scale)
        #expect(short.shows(.meetings))
        #expect(!long.shows(.meetings))
        #expect(long.shows(.name) && long.shows(.voice))
    }

    @Test("A table wide enough for every column still gives up Meetings to a cut meeting title")
    func meetingsYieldsOnAWideTable() throws {
        let scale = TranscriberTheme.zoom.factor
        let width = 900 * scale
        func voice(_ title: String) -> [PeopleListItem] {
            [.voice(UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: title, speakerLabel: "Speaker 3", createdAt: now))]
        }
        let short = PeopleTable.layout(for: voice("Sync"), tableWidth: width, scale: scale)
        let name = try #require(short.width(.name))
        #expect(short.shows(.meetings))
        // Grown until the Name column of the full table can no longer hold it.
        var title = "Zorvane quarterly planning"
        while PeopleTable.meetingLineWidth(title) <= name { title += " with partners" }
        let long = PeopleTable.layout(for: voice(title), tableWidth: width, scale: scale)
        #expect(!long.shows(.meetings))
        #expect(try #require(long.width(.name)) > name)
    }

    @Test("An unnamed voice title ends at the Last met inset after using the empty cells")
    func unnamedMeetingTitleUsesEmptyCells() throws {
        let factor = TranscriberTheme.zoom.factor
        let columns = PeopleTable.columns.filter { $0.key != .meetings }
        let layout = TranscriberTableColumnLayout(columns: columns, widths: [
            .name: 170 * factor,
            .email: 180 * factor,
            .source: 76 * factor,
            .lastMet: 88 * factor,
            .voice: PeopleTable.voiceBarsWidth,
        ])
        let dateLeading = try #require(PeopleTable.foldedMeetingDateLeading(layout: layout))
        let titleWidth = PeopleTable.meetingLineFrameWidth(dateLeading: dateLeading)
        let titleTrailing = PeopleTable.meetingLineLeading + titleWidth
        #expect(abs(titleTrailing - (dateLeading - rem(TranscriberInlineTableMetrics.cellInset))) < 0.001)
        #expect(titleWidth > (layout.width(.name) ?? 0))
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

    @Test("Voice measures the play button, bars, widest count and cell insets exactly once")
    func voiceWidthIncludesEveryPart() throws {
        let factor = TranscriberTheme.zoom.factor
        let expected = TranscriberTheme.glyphLarge + TranscriberTheme.spacing6 + rem(32)
            + TranscriberTheme.spacing6
            + TranscriberTableMeasurement.textWidth(PeopleTable.voiceWidthSample, size: TranscriberInlineTableMetrics.headerLabelSize,
                                                      weight: .medium)
            + 2 * rem(TranscriberInlineTableMetrics.cellInset)
        #expect(abs(PeopleTable.voiceBarsWidth - expected) < 0.001)
        let column = try #require(PeopleTable.columns.first { $0.key == .voice })
        // The unscaled minimum and the live measurement can differ by a point of font rounding.
        #expect(abs(column.minWidth * factor - expected) < 1.5)
        let measured = PeopleTable.measuredWidths(for: [])
        #expect((measured[.voice] ?? 0) + 0.001 >= expected)
    }

    @Test("Voice uses bars only when the full cell fits without taking a column")
    func voiceBarsHaveACompactFallback() {
        let factor = TranscriberTheme.zoom.factor
        let items: [PeopleListItem] = [.person(person("a", "Avery Quinn", samples: 3))]
        let measurements = PeopleTable.measure(for: items)
        for width in [CGFloat(312), 470, 650, 900, 1_200, 1_410, 1_440, 1_600] {
            let compact = PeopleTable.compactLayout(measurements: measurements, tableWidth: width * factor, scale: factor)
            let chosen = PeopleTable.layout(measurements: measurements, tableWidth: width * factor, scale: factor)
            for column in compact.columns {
                #expect(chosen.shows(column.key), "column \(column.key) at \(width)")
            }
            if !PeopleTable.showsVoiceBars(layout: chosen) {
                #expect(chosen == compact, "compact form at \(width)")
            }
        }
        let narrow = PeopleTable.layout(measurements: measurements, tableWidth: 312 * factor, scale: factor)
        let wide = PeopleTable.layout(measurements: measurements, tableWidth: 1_600 * factor, scale: factor)
        #expect(!PeopleTable.showsVoiceBars(layout: narrow))
        #expect(PeopleTable.showsVoiceBars(layout: wide))
        #expect((wide.width(.voice) ?? 0) + 0.5 >= PeopleTable.voiceBarsWidth)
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

    @Test("A person with several voice samples gets a row for each to play, named apart")
    func everySampleCanPlay() {
        func sample(_ id: Int64, seconds: Double, path: String?) -> PersonVoiceSample {
            PersonVoiceSample(id: id, meetingID: 1, meetingTitle: "Planning", speakerLabel: "Speaker 1", speechSeconds: seconds,
                              sampleStart: nil, sampleEnd: nil, recordingPath: path, createdAt: now)
        }
        let samples = [sample(1, seconds: 6, path: "/tmp/a.wav"), sample(2, seconds: 75, path: "/tmp/a.wav"),
                       sample(3, seconds: 9, path: nil)]
        let rows = PeopleListLogic.sampleRows(samples, playingID: 2, locale: gb, timeZone: utc)
        // Fails when only the newest sample can be heard, or two of one meeting read the same.
        #expect(rows.count == 3 && Set(rows.map(\.title)).count == 3)
        #expect(rows[0].title.hasPrefix("Planning, ") && rows[0].title.hasSuffix("· 0:06"))
        #expect(rows[1].isPlaying && rows[1].title.hasPrefix("Stop Planning, "))
        #expect(rows[0].note == nil && rows[2].note == "The recording is not kept")
        #expect(PeopleListLogic.sampleRows([samples[0]], playingID: nil).isEmpty)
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

    // MARK: - Faces as one view

    @Test("A point on the faces belongs to the person drawn on top there")
    func faceFromPosition() {
        // Fails when a shared strip opens the person underneath, or the space beside the faces opens anyone.
        func index(_ x: CGFloat) -> Int? { TranscriberAvatarStackLogic.face(at: x, face: 24, overlap: 4, count: 3) }
        #expect([0, 19.9, 20, 39.9, 40, 64].map(index) == [0, 0, 1, 1, 2, 2])
        #expect(index(-0.5) == nil)
        #expect(index(64.5) == nil)
        #expect(TranscriberAvatarStackLogic.face(at: 1, face: 24, overlap: 4, count: 0) == nil)
        let faces = CGRect(x: 100, y: 50, width: 64, height: 24)
        #expect(TranscriberAvatarStackLogic.faceFrame(2, in: faces, face: 24, overlap: 4)
            == CGRect(x: 140, y: 50, width: 24, height: 24))
    }

    @MainActor
    @Test("The keyboard still reaches every shown person, and VoiceOver hears the same names")
    func facesByKeyboardAndVoiceOver() {
        // Fails when a press without a pointer always opens the first of several people.
        func press(_ x: CGFloat?, _ count: Int) -> TranscriberAvatarStackLogic.Activation {
            TranscriberAvatarStackLogic.activation(pointerX: x, face: 24, overlap: 4, count: count)
        }
        #expect(press(nil, 1) == .open(0))
        #expect(press(nil, 3) == .choose)
        #expect(press(45, 3) == .open(2))

        var opened: [String] = []
        let links = ["Avery Quinn", "Jordan Vale"].map { name in
            TranscriberPersonLink(person: MeetingParticipantDraft(participantIdentifier: name, displayName: name),
                                  card: { TranscriberPersonCard(name: name, count: 1, last: nil, folders: []) },
                                  open: { opened.append(name) }, filter: {}, rename: {})
        }
        let choices = TranscriberAvatarStackLogic.chooserSections(links).flatMap(\.actions)
        #expect(choices.map(\.title) == ["Open Avery Quinn in People", "Open Jordan Vale in People"])
        choices.last?.perform()
        #expect(opened == ["Jordan Vale"])
        #expect(TranscriberAvatarStackLogic.cardActionName == "Show person card")
        #expect(TranscriberAvatarStack.triggerID(meetingID: 7, index: 0) == "avatar-7-0")
    }

    // MARK: - The address in a narrow table

    @Test("A hidden Email column gives the field its own line, and a Contacts person is told what it does")
    func emailInNarrowTable() {
        // Fails when Edit email aims the caret at a cell the narrow table does not draw.
        func layout(_ width: CGFloat) -> TranscriberTableColumnLayout<PeopleSortKey> {
            TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: width, scale: 1, measuredWidths: [:])
        }
        let narrow = layout(320)
        let wide = layout(1200)
        #expect(!narrow.shows(.email))
        #expect(wide.shows(.email))
        #expect(PeopleTable.showsEmailLine(layout: narrow, editing: true))
        #expect(!PeopleTable.showsEmailLine(layout: narrow, editing: false))
        #expect(!PeopleTable.showsEmailLine(layout: wide, editing: true))

        let contact = person("a", "Avery Quinn", source: .contacts, contacts: true)
        let local = person("b", "Jordan Vale")
        #expect(PeopleTable.emailNote(for: contact, editing: true)
            == "Only this Mac uses the new address. Contacts stays unchanged. Clear the field to remove the override.")
        #expect(PeopleTable.emailNote(for: contact, editing: false) == nil)
        #expect(PeopleTable.emailNote(for: local, editing: true) == nil)
    }

    @Test("The own email line starts at the row's edge, and the wide form keeps the Email column")
    func emailLineStart() {
        // Fails when the own line starts at the name again and leaves a gap at the left of the row.
        func layout(_ width: CGFloat) -> TranscriberTableColumnLayout<PeopleSortKey> {
            TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: width, scale: 1, measuredWidths: [:])
        }
        #expect(PeopleTable.emailLinesLeading(layout: layout(320)) == 0)
        let wide = layout(1200)
        let nameWidth = wide.width(.name) ?? 0
        #expect(PeopleTable.emailLinesLeading(layout: wide) >= nameWidth)
    }

    @Test("A long edited address drops the Email column so the field edits on the full line under the name")
    func longEditedAddressDropsEmailColumn() {
        let person = person("a", "Mira Lind", email: "mira@example.com", contacts: true)
        func layout(_ width: CGFloat, editing: String?) -> TranscriberTableColumnLayout<PeopleSortKey> {
            let edit = editing.map { (personID: person.personID, text: $0) }
            return PeopleTable.layout(for: [.person(person)], tableWidth: width, scale: 1, editingEmail: edit)
        }
        let wide = layout(1200, editing: nil)
        #expect(wide.shows(.email))
        if let width = wide.width(.email) {
            #expect(width >= PeopleTable.emailWholeWidth)
        }
        // A column under 180 points gives way, and the field then edits on the full line under
        // the name instead of ellipsizing the address.
        let under = layout(650, editing: nil)
        #expect(!under.shows(.email))
        #expect(PeopleTable.showsEmailLine(layout: under, editing: true))
        // The long typed address is never drawn cut in its column.
        let addressNeed = TranscriberTableMeasurement.preferredWidth(
            header: PeopleSortKey.email.title, values: ["mira.lind@example.com"],
            cellSize: TranscriberListMetrics.titleSize, sortable: true)
        for width in [CGFloat(1200), 800, 700, 650] {
            let typed = layout(width, editing: "mira.lind@example.com")
            if typed.shows(.email) {
                #expect((typed.width(.email) ?? 0) >= max(addressNeed, PeopleTable.emailWholeWidth).rounded(.down), "\(width)")
            } else {
                #expect(PeopleTable.showsEmailLine(layout: typed, editing: true), "\(width)")
            }
        }
    }

    @Test("One long address keeps the Email column, draws an empty cell and still moves under the name while typed")
    func longAddressKeepsEmailColumn() {
        // Fails when the longest address takes the Email column from everyone in a table with room.
        let factor = TranscriberTheme.zoom.factor
        let long = "alexandrina.featherstone.winterbourne.lower.marlow.office@invented.example.com"
        let items: [PeopleListItem] = [
            .person(person("a", "Alexandrina Featherstone-Winterbourne of Lower Marlow", email: long)),
            .person(person("b", "Jordan Vale", email: "jordan@example.com")),
        ]
        func layout(editing: (personID: String, text: String)? = nil) -> TranscriberTableColumnLayout<PeopleSortKey> {
            PeopleTable.layout(for: items, tableWidth: 1_000 * factor, scale: factor, editingEmail: editing)
        }
        let rest = layout()
        #expect(rest.shows(.email))
        let width = rest.width(.email) ?? 0
        #expect(width >= (PeopleTable.emailWholeWidth * factor).rounded(.down))
        #expect(!PeopleTable.showsRestingEmail(long, columnWidth: width))
        #expect(PeopleTable.showsRestingEmail("jordan@example.com", columnWidth: width))
        // A short address being typed does not lose its column to somebody else's long one.
        #expect(layout(editing: (personID: "b", text: "jordan@example.com")).shows(.email))
        let typed = layout(editing: (personID: "a", text: long))
        #expect(!typed.shows(.email))
        #expect(PeopleTable.showsEmailLine(layout: typed, editing: true))
    }

    @Test("The row actions of a Contacts person start with the address, which is what Return edits")
    func contactsPersonActionsStartWithEmail() {
        // Fails when the panel puts the Return cap on a name that cannot be typed here.
        let actions = ["rename", "edit-email", "play"].map { TranscriberAction(id: $0, title: $0, symbol: "") }
        let contact = person("a", "Avery Quinn", source: .contacts, contacts: true)
        let ordered = PeopleTable.primaryFirst(actions, for: contact)
        #expect(ordered.map(\.id) == ["edit-email", "rename", "play"])
        #expect(TranscriberActionPanelLogic.startID(in: [TranscriberActionSection(id: "person", actions: ordered)],
                                                    query: "") == "edit-email")
        #expect(PeopleTable.primaryFirst(actions, for: person("b", "Jordan Vale")).map(\.id)
            == ["rename", "edit-email", "play"])
    }

    @Test("The address is one field in its column and on the line under the name, so it keeps the keyboard")
    @MainActor
    func emailFieldKeepsKeyboardAcrossForms() async throws {
        _ = NSApplication.shared
        let person = person("a", "Mira Lind", email: "mira@example.com")
        func layout(_ width: CGFloat) -> TranscriberTableColumnLayout<PeopleSortKey> {
            TranscriberInlineTableLayout.layout(PeopleTable.columns, tableWidth: width, scale: 1, measuredWidths: [:])
        }
        let model = EmailRowModel(layout: layout(1200), email: "mira@example.com")
        let host = NSHostingView(rootView: EmailRowProbe(person: person, model: model))
        host.sizingOptions = []
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1200, height: 160),
                              styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.contentView = nil; window.close() }
        func settle() async {
            for _ in 0..<10 {
                host.layoutSubtreeIfNeeded()
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(25))
            }
        }
        func fields(in view: NSView) -> [NSTextField] {
            ((view as? NSTextField).map { $0.isEditable ? [$0] : [] } ?? []) + view.subviews.flatMap { fields(in: $0) }
        }
        func middle(_ field: NSTextField) -> CGFloat { field.convert(field.bounds, to: nil).midY }
        await settle()

        let name = try #require(fields(in: host).first { $0.stringValue == "Mira Lind" })
        let email = try #require(fields(in: host).first { $0.stringValue == "mira@example.com" })
        #expect(window.makeFirstResponder(email))
        let editor = try #require(email.currentEditor() as? NSTextView)
        editor.insertText("mira.lind@example.com", replacementRange: editor.selectedRange())
        let caret = NSRange(location: 4, length: 0)
        editor.setSelectedRange(caret)
        await settle()

        // The column goes, then comes back.
        for width in [CGFloat(320), 1200] {
            model.layout = layout(width)
            await settle()
            #expect(model.layout.shows(.email) == (width == 1200))
            #expect((abs(middle(name) - middle(email)) > 4) == (width == 320), "the field's place at \(width)")
            #expect(fields(in: host).contains { $0 === email }, "the address field was replaced at \(width)")
            #expect(email.currentEditor() === editor, "the keyboard left the address at \(width)")
            #expect(window.firstResponder === editor)
            #expect(editor.selectedRange() == caret)
            #expect(email.stringValue == "mira.lind@example.com")
        }
    }

    // MARK: - A save that fails

    private func edit(_ text: String, original: String = "Avery Quinn", column: PeopleSortKey = .name) -> PeopleEditFlow {
        var flow = PeopleEditFlow()
        flow.begin(PeopleCell(row: "a", column: column), original: original)
        flow.type(text)
        return flow
    }

    @Test("A refused save keeps the typed text open with its reason, and only a stored value closes the field")
    func refusedSaveKeepsTheText() throws {
        // Fails when the field closes before the store has answered.
        var flow = edit("Jordan Vale")
        let open = try #require(flow.edit)
        #expect(flow.submit() == .save("Jordan Vale"))
        #expect(flow.isSaving && flow.edit == open)
        // Return and the focus that leaves with it store once.
        #expect(flow.submit() == .saving)

        let taken1 = flow.failed(open, message: PeopleTable.saveFailedMessage)
        #expect(taken1)
        #expect(flow.edit?.text == "Jordan Vale")
        #expect(!flow.isSaving)
        #expect(flow.message(for: open.cell) == PeopleTable.saveFailedMessage)
        #expect(flow.refusal?.canRetry == true)

        #expect(flow.submit() == .save("Jordan Vale"))
        #expect(flow.message(for: open.cell) == nil)
        let taken2 = flow.stored(open, value: "Jordan Vale")
        #expect(taken2)
        #expect(flow.edit == nil)
    }

    @Test("An empty name and a malformed address are refused in the field, and typing clears the reason")
    func invalidValuesStayOpen() {
        var name = edit("  ")
        #expect(name.submit() == .refused(PeopleTable.emptyNameMessage))
        #expect(name.edit?.text == "  ")
        #expect(name.refusal?.canRetry == false)
        name.type("Avery")
        #expect(name.refusal == nil)

        var email = edit("avery@example", original: "", column: .email)
        #expect(email.submit() == .refused(MeetingPersonEmail.formatMessage))
        email.type("avery@example.com")
        #expect(email.submit() == .save("avery@example.com"))

        var same = edit("Avery Quinn")
        #expect(same.submit() == .closed)
        #expect(same.edit == nil)
    }

    @Test("Text typed while a save runs stays, and a late refusal waits for the field that is open")
    func lateAnswers() throws {
        var flow = edit("Jordan Vale")
        let first = try #require(flow.edit)
        _ = flow.submit()
        flow.type("Jordan Vale-Stone")
        let taken3 = flow.stored(first, value: "Jordan Vale")
        #expect(!taken3)
        #expect(flow.edit?.original == "Jordan Vale")
        #expect(flow.edit?.text == "Jordan Vale-Stone")

        var moved = edit("Jordan Vale")
        let left = try #require(moved.edit)
        _ = moved.submit()
        moved.begin(PeopleCell(row: "b", column: .name), original: "Sam Ortega")
        moved.type("Sam")
        let taken4 = moved.failed(left, message: PeopleTable.saveFailedMessage)
        #expect(!taken4)
        #expect(moved.edit?.cell.row == "b")
        moved.close()
        // The refused name opens again with its text once the other field is done.
        #expect(moved.edit == left)
        #expect(moved.message(for: left.cell) == PeopleTable.saveFailedMessage)
    }

    @Test("The review sheet is as high as its content between its two heights, and fits a small window")
    func reviewSheetHeight() {
        #expect(PeopleReviewSheetLayout.height(content: 90, minimum: 156, maximum: 520) == 156)
        #expect(PeopleReviewSheetLayout.height(content: 300, minimum: 156, maximum: 520) == 300)
        #expect(PeopleReviewSheetLayout.height(content: 900, minimum: 156, maximum: 520) == 520)
        let ideal = CGSize(width: 560, height: 520)
        #expect(PeopleReviewSheetLayout.largest(ideal: ideal, presenting: nil) == ideal)
        #expect(PeopleReviewSheetLayout.largest(ideal: ideal, presenting: CGSize(width: 500, height: 430))
            == CGSize(width: 500, height: 430))
        #expect(PeopleReviewSheetLayout.largest(ideal: ideal, presenting: CGSize(width: 1200, height: 900)) == ideal)
    }
}

extension PeopleFactsReadTests {
    @Test("A name another person has comes back with the store's reason, and any other failure asks to try again")
    @MainActor
    func storeRefusal() async throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-people-rename-\(UUID().uuidString).db")
        let store = try makeStore(at: url)
        let first = try meeting(store, offset: 0)
        let avery = try attach(store, meeting: first, identifier: "manual:fixture-21", name: "Avery Quinn", email: nil)
        _ = try attach(store, meeting: first, identifier: "manual:fixture-22", name: "Jordan Vale", email: nil)
        let model = PeopleViewModel(databaseURL: url)
        #expect(await model.rename(personID: avery, to: "Jordan Vale") == DictationStoreError.personRenameTaken.errorDescription)

        struct DiskFull: Error {}
        #expect(PeopleViewModel.saveFailure(DiskFull()) == PeopleTable.saveFailedMessage)
        #expect(!PeopleTable.marksField(PeopleTable.saveFailedMessage))
        #expect(PeopleTable.marksField(MeetingPersonEmail.formatMessage))
    }
}

// MARK: - 4. WIDTH MEMORY
extension PeopleTableTests {
    private var memoryNow: Date { Date(timeIntervalSince1970: 1_765_447_200) }

    private func memoryPerson(_ id: String, _ name: String) -> PeopleListItem {
        .person(PersonWithVoice(personID: id, displayName: name, sampleCount: 1,
                                lastHeardAt: memoryNow, meetingCount: 2, namedByContacts: false,
                                email: "\(id)@example.com", source: .local))
    }

    private var memoryItems: [PeopleListItem] {
        [memoryPerson("a", "Avery Quinn"), memoryPerson("b", "Jordan Vale"),
         .voice(UnnamedVoiceRow(id: 3, meetingID: 7, meetingTitle: "Invented sync",
                                speakerLabel: "Speaker 3", createdAt: memoryNow))]
    }

    @Test("96 widths that change no row measure the cells once")
    @MainActor
    func measuresOnceOver96Widths() {
        let memory = PeopleTableWidthMemory()
        let factor = TranscriberTheme.zoom.factor
        for step in 0..<96 {
            _ = memory.layout(for: memoryItems, tableWidth: 1_500 - CGFloat(step * 4), scale: factor, factor: factor)
        }
        #expect(memory.measurementsMade == 1)
    }

    @Test("the kept cells lay out every width as a fresh measure does, and a changed input measures again")
    @MainActor
    func keptCellsLayOutAsFreshOnes() {
        let memory = PeopleTableWidthMemory()
        let factor = TranscriberTheme.zoom.factor
        let width = 900 * factor
        for tableWidth in [width, 700 * factor, 1_200 * factor] {
            let kept = memory.layout(for: memoryItems, tableWidth: tableWidth, scale: factor, factor: factor)
            let fresh = PeopleTable.layout(for: memoryItems, tableWidth: tableWidth, scale: factor)
            #expect(kept == fresh)
        }
        #expect(memory.measurementsMade == 1)
        // A changed row measures again.
        _ = memory.layout(for: memoryItems + [memoryPerson("c", "Cleo Invented")],
                          tableWidth: width, scale: factor, factor: factor)
        #expect(memory.measurementsMade == 2)
        // An open address edit measures again.
        _ = memory.layout(for: memoryItems, tableWidth: width, scale: factor, factor: factor,
                          editingEmail: (personID: "a", text: "avery@example.com"))
        #expect(memory.measurementsMade == 3)
        // Another zoom measures again.
        _ = memory.layout(for: memoryItems, tableWidth: width, scale: factor, factor: factor * 2)
        #expect(memory.measurementsMade == 4)
    }
}

// MARK: - 5. ROW PROBE
@MainActor
@Observable
private final class EmailRowModel {
    var layout: TranscriberTableColumnLayout<PeopleSortKey>
    var email: String

    init(layout: TranscriberTableColumnLayout<PeopleSortKey>, email: String) {
        self.layout = layout
        self.email = email
    }
}

/// One person's row with its address open, over the columns the test hands it.
private struct EmailRowProbe: View {
    let person: PersonWithVoice
    let model: EmailRowModel
    @FocusState private var focus: PeopleCell?

    var body: some View {
        PeopleTableRow(person: person, layout: model.layout, isSelected: true, isHovered: false, isExpanded: false,
                       isPlaying: false, focus: $focus, isEditing: false, name: .constant(person.displayName),
                       isEditingEmail: true,
                       email: Binding(get: { model.email }, set: { model.email = $0 }),
                       onHover: { _ in }, onClick: {}, onToggleFold: {}, onPlay: {}, onLockedName: {},
                       onSubmit: {}, onTab: { _, _ in false })
    }
}
