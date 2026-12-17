// ───────────────────────────────────────────────────────────────
// MODULE: People List Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import MuesliCore
import Testing
@testable import MuesliNativeApp

// MARK: - 1. LIST
@Suite("People list layout")
struct PeopleListLayoutTests {
    private let utc = TimeZone(identifier: "UTC")!
    private let gb = Locale(identifier: "en_GB")
    private let heard = Date(timeIntervalSince1970: 1_765_447_200)

    private func person(_ id: String, _ name: String, meetings: Int = 4, samples: Int = 1) -> PersonWithVoice {
        PersonWithVoice(personID: id, displayName: name, sampleCount: samples, lastHeardAt: heard, meetingCount: meetings)
    }

    private func voice(_ id: Int64, _ label: String, meeting: String) -> UnnamedVoiceRow {
        UnnamedVoiceRow(id: id, meetingID: 7, meetingTitle: meeting, speakerLabel: label, createdAt: heard)
    }

    @Test("Unnamed voices come first, since they need a name, and named voices follow in the same list")
    func sectionsInOrder() {
        let sections = PeopleListLogic.sections(people: [person("a", "Avery Quinn"), person("b", "Jordan Vale")],
                                                unnamed: [voice(3, "Speaker 3", meeting: "Planning")],
                                                query: "", scope: .everyone)
        #expect(sections.map(\.title) == ["Unnamed voices", "Voices"])
        #expect(PeopleListLogic.order(sections) == ["voice:3", "person:a", "person:b"])
        #expect(PeopleListLogic.sections(people: [person("a", "Avery Quinn")], unnamed: [voice(3, "Speaker 3", meeting: "Planning")],
                                         query: "", scope: .unnamed).map(\.id) == ["unnamed"])
        #expect(PeopleListLogic.sections(people: [person("a", "Avery Quinn")], unnamed: [voice(3, "Speaker 3", meeting: "Planning")],
                                         query: "", scope: .named).map(\.id) == ["voices"])
    }

    @Test("Each section opens with a hero: an amber call to name the unnamed, and voice memory with the person heard most")
    func sectionHeroes() {
        let people = [person("a", "Avery Quinn", meetings: 4), person("b", "Jordan Vale", meetings: 7)]
        let sections = PeopleListLogic.sections(people: people, unnamed: [voice(3, "Speaker 3", meeting: "Planning")],
                                                query: "", scope: .everyone)
        let unnamed = PeopleListLogic.hero(for: sections[0], totalPeople: people, totalUnnamed: 1, truncated: false)
        #expect(unnamed?.eyebrow == "Action needed")
        #expect(unnamed?.title == "1 unnamed voice")
        #expect(unnamed?.needsAction == true)
        #expect(PeopleListLogic.hero(for: sections[0], totalPeople: people, totalUnnamed: 50, truncated: true)?.title == "50+ unnamed voices")
        let named = PeopleListLogic.hero(for: sections[1], totalPeople: people, totalUnnamed: 1, truncated: false)
        #expect(named?.title == "2 named voices")
        #expect(named?.meta == "Most heard: Jordan Vale, 7 meetings")
        #expect(named?.needsAction == false)
    }

    @Test("While a search narrows the list the heroes count the rows shown, and one voice reads singular")
    func heroesFollowSearch() {
        let people = [person("a", "Avery Quinn", meetings: 4), person("b", "Jordan Vale", meetings: 7)]
        let sections = PeopleListLogic.sections(people: people, unnamed: [voice(3, "Speaker 3", meeting: "Planning")],
                                                query: "avery", scope: .everyone)
        let named = PeopleListLogic.hero(for: sections[0], totalPeople: people, totalUnnamed: 1, truncated: false, searching: true)
        #expect(named?.title == "1 of 2 named voices")
        #expect(named?.meta == "Most heard: Avery Quinn, 4 meetings")
        let all = PeopleListLogic.sections(people: people, unnamed: [voice(3, "Speaker 3", meeting: "Planning")],
                                           query: "", scope: .everyone)
        let unnamed = PeopleListLogic.hero(for: all[0], totalPeople: people, totalUnnamed: 1, truncated: false)
        #expect(unnamed?.detail.hasPrefix("This voice was heard") == true)
        let many = PeopleListLogic.hero(for: all[0], totalPeople: people, totalUnnamed: 4, truncated: false)
        #expect(many?.detail.hasPrefix("These voices were heard") == true)
    }

    @Test("The person heard most wins on meetings, then on the latest voice, and nobody without a meeting")
    func mostHeardTies() {
        let early = PersonWithVoice(personID: "a", displayName: "Avery Quinn", sampleCount: 1, lastHeardAt: heard, meetingCount: 3)
        let late = PersonWithVoice(personID: "b", displayName: "Jordan Vale", sampleCount: 1,
                                   lastHeardAt: heard.addingTimeInterval(60), meetingCount: 3)
        #expect(PeopleListLogic.mostHeard([early, late])?.personID == "b")
        #expect(PeopleListLogic.mostHeard([person("c", "Sam Ortega", meetings: 0)]) == nil)
    }

    @Test("A search keeps the rows that hold every word, an unnamed voice by its meeting too, and drops empty sections")
    func searchFilters() {
        let people = [person("a", "Avery Quinn"), person("b", "Jordan Vale")]
        let unnamed = [voice(3, "Speaker 3", meeting: "Zorvane planning")]
        #expect(PeopleListLogic.order(PeopleListLogic.sections(people: people, unnamed: unnamed, query: "avery", scope: .everyone))
                == ["person:a"])
        #expect(PeopleListLogic.order(PeopleListLogic.sections(people: people, unnamed: unnamed, query: "zorvane speaker", scope: .everyone))
                == ["voice:3"])
        #expect(PeopleListLogic.sections(people: people, unnamed: unnamed, query: "nobody", scope: .everyone).isEmpty)
    }

    @Test("Rows carry meetings and samples, an unnamed voice its day and the return key that names it")
    func rowAccessories() {
        #expect(PeopleListLogic.accessories(for: .person(person("a", "Avery Quinn"))) == [.text("4 meetings"), .text("1 sample")])
        #expect(PeopleListLogic.accessories(for: .person(person("a", "Avery Quinn", meetings: 1, samples: 0)))
                == [.text("1 meeting"), .text("0 samples")])
        #expect(PeopleListLogic.accessories(for: .voice(voice(3, "Speaker 3", meeting: "Planning")), locale: gb, timeZone: utc)
                == [.text("11 Dec"), .shortcut(.returnKey), .text("name")])
    }

    @Test("The bar counts every row, the pane names the day heard and a sample its length")
    func words() {
        #expect(PeopleListLogic.peopleCount(1) == "1 person")
        #expect(PeopleListLogic.peopleCount(3) == "3 people")
        #expect(PeopleListLogic.lastHeard(heard, locale: gb, timeZone: utc) == "Last heard 11 Dec 2025")
        let ranged = PersonVoiceSample(id: 1, meetingID: 1, meetingTitle: "m", speakerLabel: "Speaker 1", speechSeconds: 40,
                                       sampleStart: 5, sampleEnd: 11, recordingPath: nil, createdAt: heard)
        #expect(PeopleListLogic.sampleLength(ranged) == "0:06")
        // Without a kept range the length falls back to the speech the sample holds.
        let unranged = PersonVoiceSample(id: 2, meetingID: 1, meetingTitle: "m", speakerLabel: "Speaker 1", speechSeconds: 75,
                                         sampleStart: nil, sampleEnd: nil, recordingPath: nil, createdAt: heard)
        #expect(PeopleListLogic.sampleLength(unranged) == "1:15")
    }

    @Test("Return plays a person's sample or names an unnamed voice, and the first row is selected by default")
    func primaryAndSelection() {
        #expect(PeopleListLogic.primaryLabel(for: .person(person("a", "Avery Quinn"))) == "Play sample")
        #expect(PeopleListLogic.primaryLabel(for: .voice(voice(3, "Speaker 3", meeting: "m"))) == "Name voice")
        #expect(PeopleListLogic.primaryLabel(for: nil) == nil)
        #expect(PeopleListLogic.effectiveSelection(nil, order: ["person:a", "voice:3"]) == "person:a")
        #expect(PeopleListLogic.effectiveSelection("voice:3", order: ["person:a", "voice:3"]) == "voice:3")
        #expect(PeopleListLogic.effectiveSelection("person:gone", order: []) == nil)
    }

    @Test("A second sheet waits until the first is dismissed, and closing drops the wait")
    func sheetFlow() {
        var flow = PeopleSheetFlow()
        flow.open(.settings)
        #expect(flow.presented == .settings)
        flow.open(.review)
        #expect(flow.presented == nil && flow.pending == .review)
        flow.didDismiss()
        #expect(flow.presented == .review && flow.pending == nil)
        flow.open(.review)
        #expect(flow.presented == .review)
        flow.open(.settings)
        flow.close()
        flow.didDismiss()
        #expect(flow.presented == nil && flow.pending == nil)
    }

    @Test("A merge selects the person it kept by that person's row id")
    func mergeSelection() {
        #expect(PeopleListLogic.personItemID("abc") == PeopleListItem.person(person("abc", "Avery Quinn")).id)
    }

    @Test("The People keys are free in the app menu and distinct")
    @MainActor
    func keysAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in PeopleShortcuts.listShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
        #expect(Set(PeopleShortcuts.listShortcuts).count == PeopleShortcuts.listShortcuts.count)
        #expect(PeopleShortcuts.rename.label == "⌘R")
        #expect(PeopleShortcuts.merge.label == "⇧⌘M")
        #expect(PeopleShortcuts.forget.label == "⌃X")
    }

    @Test("People gives its bottom edge to the action bar with the folded composer")
    func bottomEdge() {
        #expect(MeetingsBottomEdge.layout(tab: .people, navigation: .browser, searchActive: false,
                                          showsPeople: false, chatPanelOpen: false) == (.collapsed, true))
        #expect(MeetingsBottomEdge.layout(tab: .people, navigation: .browser, searchActive: false,
                                          showsPeople: false, chatPanelOpen: true) == (.panel, true))
    }
}

// MARK: - 2. STORE
@MainActor
@Suite("People store reads and rename", .serialized)
struct PeopleStoreTests {
    private let start = Date(timeIntervalSince1970: 1_775_000_000)

    private func makeStore() throws -> DictationStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("muesli-people-store-\(UUID().uuidString).db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        return store
    }

    private func meeting(_ store: DictationStore, _ title: String, offset: TimeInterval = 0) throws -> Int64 {
        try store.insertMeeting(title: title, calendarEventID: nil, startTime: start.addingTimeInterval(offset),
                                endTime: start.addingTimeInterval(offset + 60), rawTranscript: "", formattedNotes: "",
                                micAudioPath: nil, systemAudioPath: nil)
    }

    @discardableResult
    private func attach(_ store: DictationStore, meetingID: Int64, identifier: String, name: String,
                        email: String? = nil) throws -> String {
        try store.attachMeetingParticipant(meetingID: meetingID, participant: MeetingParticipantDraft(
            participantIdentifier: identifier, displayName: name, emailAddress: email))
        return try #require(try store.searchMeetingPeople(query: name).first { $0.displayName == name }?.personID)
    }

    @Test("A person's meetings count once each, newest first, and a deleted meeting drops out")
    func meetingsOfAPerson() throws {
        let store = try makeStore()
        let first = try meeting(store, "First")
        let second = try meeting(store, "Second", offset: 3_600)
        let gone = try meeting(store, "Gone", offset: 7_200)
        let personID = try attach(store, meetingID: first, identifier: "manual:fixture-a", name: "Fixture A")
        try attach(store, meetingID: second, identifier: "manual:fixture-a", name: "Fixture A")
        try attach(store, meetingID: gone, identifier: "manual:fixture-a", name: "Fixture A")
        try store.deleteMeeting(id: gone)

        #expect(try store.personMeetings(personID: personID).map(\.title) == ["Second", "First"])
        #expect(try store.meetingCountsByPerson()[personID] == 2)
        #expect(try store.meetingCountsByPerson()["nobody"] == nil)
    }

    @Test("A rename stores the trimmed name, and refuses an empty name, a taken name and a Contacts name")
    func rename() throws {
        let store = try makeStore()
        let meetingID = try meeting(store, "Named")
        let typed = try attach(store, meetingID: meetingID, identifier: "manual:fixture-b", name: "Fixture B")
        try attach(store, meetingID: meetingID, identifier: "manual:fixture-c", name: "Fixture C")
        let contact = try attach(store, meetingID: meetingID, identifier: "contact:fixture-d", name: "Fixture D")

        try store.renamePerson(personID: typed, to: "  Fixture E  ")
        #expect(try store.searchMeetingPeople(query: "Fixture E").first?.personID == typed)
        #expect(try store.contactNamedPeople() == [contact])

        #expect(refusal { try store.renamePerson(personID: typed, to: "   ") } == "empty")
        #expect(refusal { try store.renamePerson(personID: typed, to: "fixture c") } == "taken")
        #expect(refusal { try store.renamePerson(personID: contact, to: "Fixture F") } == "contacts")
        #expect(refusal { try store.renamePerson(personID: "person:missing", to: "Fixture G") } == "empty")
        #expect(DictationStoreError.personRenameTaken.errorDescription?.contains("Merge") == false)
    }

    /// Names the rename refusal a call threw, so each check pins the case and its message.
    private func refusal(_ body: () throws -> Void) -> String? {
        do {
            try body()
            return nil
        } catch DictationStoreError.invalidPersonName {
            return "empty"
        } catch DictationStoreError.personRenameTaken {
            return "taken"
        } catch DictationStoreError.personNamedByContacts {
            return "contacts"
        } catch {
            return "other: \(error)"
        }
    }

    @Test("The model renames and merges, and says why when the store refuses")
    func modelRenameAndMerge() async throws {
        let store = try makeStore()
        let meetingID = try meeting(store, "Shared")
        let keep = try attach(store, meetingID: meetingID, identifier: "calendar:fixture-h", name: "Fixture H", email: "h@example.com")
        let other = try attach(store, meetingID: meetingID, identifier: "calendar:fixture-i", name: "Fixture I", email: "h@example.com")
        let model = PeopleViewModel(databaseURL: store.resolvedDatabaseURL)

        #expect(await model.rename(personID: keep, to: "Fixture J") == nil)
        #expect(await model.rename(personID: keep, to: "") == DictationStoreError.invalidPersonName.errorDescription)

        #expect(await model.merge(targetID: keep, sourceID: other) == nil)
        #expect(try store.searchMeetingPeople(query: "Fixture").compactMap(\.personID).allSatisfy { $0 == keep })
        #expect(await model.merge(targetID: keep, sourceID: keep) == DictationStoreError.invalidPeopleMerge.errorDescription)
    }

    @Test("Selecting a person loads their meetings and merge candidates with the samples")
    func selectionLoadsTheDetail() async throws {
        let store = try makeStore()
        let meetingID = try meeting(store, "Detail")
        let personID = try attach(store, meetingID: meetingID, identifier: "calendar:fixture-k", name: "Fixture K", email: "k@example.com")
        try attach(store, meetingID: meetingID, identifier: "calendar:fixture-l", name: "Fixture L", email: "k@example.com")
        let model = PeopleViewModel(databaseURL: store.resolvedDatabaseURL)

        await model.select(personID: personID)
        #expect(model.meetings.map(\.title) == ["Detail"])
        #expect(model.mergeCandidates.count == 1)
        await model.select(personID: nil)
        #expect(model.meetings.isEmpty && model.mergeCandidates.isEmpty)
    }
}
