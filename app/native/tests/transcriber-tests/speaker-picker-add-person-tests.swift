// ───────────────────────────────────────────────────────────────
// MODULE: Speaker Picker Add Person Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import HeadlessPresentationTestSupport
import SQLite3
import TranscriberCore
import SwiftUI
import Testing
@testable import TranscriberApp

/// The picker offers `Add "<name>"` when a typed name belongs to nobody yet. These tests hold the rules
/// for when the row shows, how the keyboard reaches it, the write behind it and what a failed write
/// leaves, over synthetic stores and invented names.
@MainActor
@Suite("Speaker picker add person", .serialized)
struct SpeakerPickerAddPersonTests {
    private typealias Picker = MeetingSpeakerAssignmentView

    // MARK: - Fixtures

    private struct Fixture {
        let directory: URL
        let databaseURL: URL
        let store: DictationStore
        let meetingID: Int64
        let miraID: String
    }

    private func makeFixture() throws -> Fixture {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-picker-add-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let databaseURL = directory.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: databaseURL)
        try store.migrateIfNeeded()
        let start = Date(timeIntervalSince1970: 1_774_000_000)
        let meetingID = try store.insertMeeting(
            title: "Synthetic add-person meeting", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(80), rawTranscript: "", formattedNotes: "",
            micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil
        )
        for (identifier, name) in [("synthetic-1", "Mira Quillet"), ("synthetic-2", "Zéd Telodo")] {
            try store.attachMeetingParticipant(
                meetingID: meetingID,
                participant: MeetingParticipantDraft(participantIdentifier: identifier, displayName: name, emailAddress: nil)
            )
        }
        let mira = try #require(try store.searchMeetingPeople(query: "Mira").first?.personID)
        return Fixture(directory: directory, databaseURL: databaseURL, store: store, meetingID: meetingID, miraID: mira)
    }

    private func people(_ fixture: Fixture) throws -> [String] {
        try fixture.store.searchMeetingPeople(query: "", limit: 100).map(\.displayName).sorted()
    }

    private func find<T: NSView>(_ type: T.Type, in view: NSView) -> T? {
        if let match = view as? T { return match }
        for sub in view.subviews { if let found = find(type, in: sub) { return found } }
        return nil
    }

    private final class Calls {
        var chosen: [String] = []
        var added: [String] = []
        var cancels = 0
    }

    /// A picker in a window with its search field and the coordinator that carries its keys.
    private struct Hosted {
        let window: NSWindow
        let host: NSHostingView<Picker>
        let field: NSTextField
        let coordinator: TranscriberSearchFieldPickerCoordinator

        func type(_ text: String) {
            field.stringValue = text
            coordinator.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: field))
        }

        func press(_ selector: Selector) {
            _ = coordinator.control(field, textView: NSTextView(), doCommandBy: selector)
        }

        func pressReturn() { press(#selector(NSResponder.insertNewline(_:))) }
        func pressDown() { press(#selector(NSResponder.moveDown(_:))) }

        func capture() -> Data? {
            host.layoutSubtreeIfNeeded()
            guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
            host.cacheDisplay(in: host.bounds, to: bitmap)
            return bitmap.representation(using: .png, properties: [:])
        }

        func close() { window.contentView = nil }
        /// Clicks down the list at one x, from the top, until `done` says a click landed, and returns
        /// whether one did. The rows are 32 pt tall, so a 6 pt step reaches every row.
        func clickDownTheList(x: CGFloat, until done: () -> Bool) async -> Bool {
            TranscriberHeadlessPresentationOrderInTransparent(window)
            var top: CGFloat = 60
            while top < host.bounds.height {
                let point = NSPoint(x: x, y: host.bounds.height - top)
                for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                    if let event = NSEvent.mouseEvent(
                        with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                        windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
                    ) { window.sendEvent(event) }
                }
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(40))
                if done() { return true }
                top += 6
            }
            return false
        }
    }

    private func host(
        _ fixture: Fixture,
        calls: Calls,
        add: ((String) async throws -> Void)?
    ) throws -> Hosted {
        _ = NSApplication.shared
        let view = Picker(
            label: "Speaker 1", currentPersonID: nil, databaseURL: fixture.databaseURL,
            onChoose: { calls.chosen.append($0) }, onCancel: { calls.cancels += 1 }, onAddPerson: add
        )
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(x: 0, y: 0, width: 340, height: 420)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        let field = try #require(find(NSTextField.self, in: host))
        let coordinator = try #require(field.delegate as? TranscriberSearchFieldPickerCoordinator)
        return Hosted(window: window, host: host, field: field, coordinator: coordinator)
    }

    /// Polls every 50 ms until the condition holds. The deadline is generous because the rows land
    /// late on a loaded machine, and a slow machine must lengthen the wait and never the assertion.
    private func waitUntil(timeout: TimeInterval = 20, _ condition: () -> Bool) async -> Bool {
        for _ in 0..<Int(timeout * 20) {
            if condition() { return true }
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(50))
        }
        return condition()
    }

    /// Waits until the picture leaves `old` and then holds still over a few polls. The read runs
    /// only after a typing pause and the field already shows the text, so the picture leaves `old`
    /// when the rows of the text now in the field have landed.
    private func waitForRows(_ hosted: Hosted, leaving old: Data?) async -> Bool {
        var last: Data?
        var steady = 0
        return await waitUntil {
            let now = hosted.capture()
            steady = now != old && now == last ? steady + 1 : 0
            last = now
            return steady >= 3
        }
    }

    /// A short pause after a condition has held, so a negative assertion sees the work a later turn
    /// still owes it, such as an add the picker must never run.
    private func settle(_ milliseconds: Int) async {
        for _ in 0..<(milliseconds / 50) {
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    // MARK: - When the row shows

    @Test("the row shows for a name nobody has, trimmed, and never for an empty or blank query")
    func rowShowsForANewName() {
        #expect(Picker.addRowName(query: "Nova Quilt", loadedQuery: "Nova Quilt", names: []) == "Nova Quilt")
        #expect(Picker.addRowName(query: "  Nova Quilt \n", loadedQuery: "  Nova Quilt \n", names: ["Mira Quillet"]) == "Nova Quilt")
        // A partial name still offers a new person, because only an equal name is the same person.
        #expect(Picker.addRowName(query: "Mira", loadedQuery: "Mira", names: ["Mira Quillet"]) == "Mira")
        #expect(Picker.addRowName(query: "", loadedQuery: "", names: []) == nil)
        #expect(Picker.addRowName(query: "   ", loadedQuery: "   ", names: []) == nil)
    }

    @Test("a picker given no way to add never offers the row")
    func noWayToAddNoRow() {
        #expect(Picker.offeredAddName(canAdd: false, query: "Nova", loadedQuery: "Nova", names: []) == nil)
        #expect(Picker.offeredAddName(canAdd: true, query: "Nova", loadedQuery: "Nova", names: []) == "Nova")
    }

    @Test("the row waits for the rows of the text now in the field")
    func rowWaitsForTheRows() {
        #expect(Picker.addRowName(query: "Nova", loadedQuery: nil, names: []) == nil)
        #expect(Picker.addRowName(query: "Nova", loadedQuery: "Nov", names: []) == nil)
        #expect(Picker.addRowName(query: "Nova", loadedQuery: "Nova", names: []) == "Nova")
    }

    @Test("a loaded person with the same name, without case or accents, hides the row")
    func rowHidesForAnExistingName() {
        let names = ["Mira Quillet", "Zéd Telodo"]
        #expect(Picker.addRowName(query: "Mira Quillet", loadedQuery: "Mira Quillet", names: names) == nil)
        #expect(Picker.addRowName(query: "mira QUILLET", loadedQuery: "mira QUILLET", names: names) == nil)
        #expect(Picker.addRowName(query: " Mira Quillet ", loadedQuery: " Mira Quillet ", names: names) == nil)
        #expect(Picker.addRowName(query: "Zed Telodo", loadedQuery: "Zed Telodo", names: names) == nil)
        #expect(Picker.addRowName(query: "zéd telodo", loadedQuery: "zéd telodo", names: ["Zed Telodo"]) == nil)
    }

    @Test("an address, a number, a numbered speaker label or a reserved label never gets the row")
    func rowHidesForRefusedNames() {
        for text in ["mira@example.test", "+31 6 1234 5678", "06-123 456 78", "Speaker 1", "Local speaker 12"] + SpeakerVoiceprintMatcher.reservedLabels.sorted() {
            #expect(Picker.addRowName(query: text, loadedQuery: text, names: []) == nil, "\(text) got the row")
        }
        // An unnumbered word that is not a reserved label is a name.
        #expect(Picker.addRowName(query: "Speaker", loadedQuery: "Speaker", names: []) == "Speaker")
    }

    @Test("the shared rule names the problem of each refused value and accepts a name")
    func sharedNameRule() {
        #expect(SpeakerNameLayer.newPersonNameProblem("mira@example.test") == .identifier)
        #expect(SpeakerNameLayer.newPersonNameProblem("+31 6 1234 5678") == .identifier)
        #expect(SpeakerNameLayer.newPersonNameProblem("Speaker 3") == .speakerLabel)
        #expect(SpeakerNameLayer.newPersonNameProblem("Local speaker 3") == .speakerLabel)
        for label in SpeakerVoiceprintMatcher.reservedLabels {
            #expect(SpeakerNameLayer.newPersonNameProblem(label) == .speakerLabel)
        }
        #expect(SpeakerNameLayer.newPersonNameProblem("  Speaker 3  ") == .speakerLabel)
        #expect(SpeakerNameLayer.newPersonNameProblem("Nova Quilt") == nil)
    }

    // MARK: - Layout and keys

    @Test("the list state and height keep an empty query as it was and give the Add row its place")
    func listStateWithTheAddRow() {
        // Without the row nothing changes.
        #expect(Picker.listState(loaded: true, failed: false, rowCount: 0, query: "Nova") == .empty("No one matches that search."))
        #expect(Picker.listHeight(rowCount: 0) == Picker.messageHeight)
        #expect(Picker.listHeight(rowCount: 3) == 3 * Picker.rowHeight)
        // With no people the row replaces the message, in the message's own height.
        #expect(Picker.listState(loaded: true, failed: false, rowCount: 0, query: "Nova", showsAdd: true) == .rows)
        #expect(Picker.listHeight(rowCount: 0, showsAdd: true) == Picker.messageHeight)
        // With people the row is one more row, and the list still stops at the limit.
        #expect(Picker.listHeight(rowCount: 3, showsAdd: true) == 4 * Picker.rowHeight)
        #expect(Picker.listHeight(rowCount: Picker.visibleRowLimit, showsAdd: true) == CGFloat(Picker.visibleRowLimit) * Picker.rowHeight)
        // A failed read never offers the row.
        #expect(Picker.listState(loaded: true, failed: true, rowCount: 0, query: "Nova", showsAdd: true) == .failed)
    }

    @Test("Down reaches the Add row after the people and stops there")
    func arrowKeysReachTheAddRow() {
        let ids = Picker.rowIDs(personIDs: ["a", "b"], addName: "Nova")
        #expect(ids == ["a", "b", Picker.addRowID])
        #expect(Picker.movedHighlight("b", by: 1, in: ids) == Picker.addRowID)
        #expect(Picker.movedHighlight(Picker.addRowID, by: 1, in: ids) == Picker.addRowID)
        #expect(Picker.movedHighlight(Picker.addRowID, by: -1, in: ids) == "b")
        #expect(Picker.movedHighlight(nil, by: -1, in: ids) == Picker.addRowID)
        #expect(Picker.rowIDs(personIDs: ["a"], addName: nil) == ["a"])
        // With no people the Add row is the only row and starts highlighted.
        #expect(Picker.keptHighlight(nil, in: Picker.rowIDs(personIDs: [], addName: "Nova")) == Picker.addRowID)
        // With people the first match takes the highlight, so Return still picks the best match.
        #expect(Picker.keptHighlight(nil, in: ids) == "a")
        #expect(Picker.highlightAfterRead(nil, personIDs: ["a", "b"], addName: "Nova") == "a")
        #expect(Picker.highlightAfterRead("b", personIDs: ["a", "b"], addName: "Nova") == "b")
        // An Add highlight stays while nobody matches, and gives way to the best match once people are listed.
        #expect(Picker.highlightAfterRead(Picker.addRowID, personIDs: [], addName: "Nova") == Picker.addRowID)
        #expect(Picker.highlightAfterRead(Picker.addRowID, personIDs: ["a", "b"], addName: "Nova") == "a")
        #expect(Picker.highlightAfterRead(Picker.addRowID, personIDs: ["a"], addName: nil) == "a")
        #expect(Picker.highlightAfterRead(Picker.addRowID, personIDs: [], addName: nil) == nil)
    }

    @Test("Return chooses the Add row only when it is highlighted and the rows answer the text")
    func returnChoosesTheAddRow() {
        let ids = ["a"]
        #expect(Picker.returnSelection(highlighted: Picker.addRowID, ids: ids, addName: "Nova", loadedQuery: "Nova", query: "Nova") == .addPerson("Nova"))
        #expect(Picker.returnSelection(highlighted: "a", ids: ids, addName: "Nova", loadedQuery: "Nova", query: "Nova") == .person("a"))
        // A stale query never chooses it.
        #expect(Picker.returnSelection(highlighted: Picker.addRowID, ids: ids, addName: "Nova", loadedQuery: "Nov", query: "Nova") == nil)
        #expect(Picker.returnSelection(highlighted: Picker.addRowID, ids: ids, addName: "Nova", loadedQuery: nil, query: "Nova") == nil)
        // No row, no choice, even with the highlight left on it.
        #expect(Picker.returnSelection(highlighted: Picker.addRowID, ids: ids, addName: nil, loadedQuery: "Nova", query: "Nova") == nil)
        #expect(Picker.returnSelection(highlighted: nil, ids: ids, addName: "Nova", loadedQuery: "Nova", query: "Nova") == nil)
    }

    // MARK: - The write

    @Test("adding writes the person into the meeting's people and names the label after them")
    func addWritesThePersonAndTheName() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let model = MeetingSpeakerNamesModel(meetingID: fixture.meetingID, databaseURL: fixture.databaseURL)
        try await model.addPerson(label: "Speaker 1", name: "  Nova Quilt ")
        #expect(try people(fixture).contains("Nova Quilt"))
        #expect(try people(fixture).count == 3)
        #expect(try fixture.store.speakerDisplayNames(meetingID: fixture.meetingID)["Speaker 1"] == "Nova Quilt")
        // The model re-reads, so the transcript shows the name at once.
        #expect(model.displayName(for: "Speaker 1") == "Nova Quilt")
        let applied = try fixture.store.speakerAssignments(meetingID: fixture.meetingID).filter { $0.speakerLabel == "Speaker 1" }
        #expect(applied.count == 1 && applied[0].state == .applied && applied[0].locked && applied[0].source == .user)
    }

    @Test("a name someone has, without case or accents, throws personNameTaken and writes nothing")
    func addRefusesATakenName() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let model = MeetingSpeakerNamesModel(meetingID: fixture.meetingID, databaseURL: fixture.databaseURL)
        let before = try people(fixture)
        for taken in ["Mira Quillet", "mira quillet", "ZED TELODO"] {
            do {
                try await model.addPerson(label: "Speaker 1", name: taken)
                Issue.record("\(taken) was added")
            } catch DictationStoreError.personNameTaken {
            } catch {
                Issue.record("\(taken) threw \(error)")
            }
        }
        #expect(try people(fixture) == before)
        #expect(try fixture.store.speakerDisplayNames(meetingID: fixture.meetingID)["Speaker 1"] == nil)
        #expect(try fixture.store.speakerAssignments(meetingID: fixture.meetingID).isEmpty)
    }

    // MARK: - The picker of a transcript row

    /// Stores enough people that a list cut at 100 loses the later ones. The numbers sort by themselves.
    private func addCrowd(_ fixture: Fixture, count: Int = 130) throws {
        for index in 0..<count {
            try fixture.store.attachMeetingParticipant(
                meetingID: fixture.meetingID,
                participant: MeetingParticipantDraft(participantIdentifier: "crowd-\(index)",
                                                     displayName: "Crowd member \(1_000 + index)", emailAddress: nil)
            )
        }
    }

    /// Makes every write of a speaker name fail, as a full or locked disk does.
    private func refuseNames(_ fixture: Fixture) throws {
        var db: OpaquePointer?
        #expect(sqlite3_open(fixture.databaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        for event in ["INSERT", "UPDATE", "DELETE"] {
            #expect(sqlite3_exec(db, """
                CREATE TRIGGER refuse_\(event.lowercased()) BEFORE \(event) ON meeting_speaker_assignments
                BEGIN SELECT RAISE(ABORT, 'refused'); END
                """, nil, nil, nil) == SQLITE_OK)
        }
    }

    private func pick(_ target: TranscriptSpeakerPick.Target, line: Int? = nil) -> TranscriptSpeakerPick {
        TranscriptSpeakerPick(label: "Speaker 1", shownName: "Speaker 1", sourceLine: line,
                              scope: line == nil ? .speaker : .line, target: target)
    }

    @Test("the picker lists everyone, and typing finds a person far past the first hundred")
    func pickerFindsEveryone() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try addCrowd(fixture)
        let model = MeetingSpeakerNamesModel(meetingID: fixture.meetingID, databaseURL: fixture.databaseURL)
        await model.reload()
        #expect(model.people.count == 132)
        var chosen: [TranscriptSpeakerPick.Target] = []
        let sections = TranscriptSpeakerPicker.sections(label: "Speaker 1", sourceLine: 0, people: model.people,
                                                        currentPersonID: nil, perform: { chosen.append($0.target) })
        let found = TranscriberActionPanelLogic.flattened(TranscriberActionPanelLogic.filtered(sections, query: "zed telodo"))
        #expect(found.map(\.title) == ["Zéd Telodo"])
        found.first?.perform()
        let zed = try #require(try fixture.store.searchMeetingPeople(query: "Telodo").first?.personID)
        #expect(chosen == [.person(id: zed, name: "Zéd Telodo")])
        // The page of one line filters the same people.
        let line = sections.flatMap(\.actions).last?.children ?? []
        #expect(TranscriberActionPanelLogic.flattened(TranscriberActionPanelLogic.filtered(line, query: "1129")).count == 1)
        // A caller that names a number still gets the bounded read.
        #expect(try fixture.store.searchMeetingPeople(query: "", limit: 500).count == 100)
    }

    @Test("a list of everyone builds only the rows in view and stands as high as a shorter full one")
    func longListKeepsItsHeight() {
        func panel(_ count: Int) -> (lazy: Bool, height: CGFloat) {
            let people = (0..<count).map { TranscriptSpeakerPerson(personID: "p\($0)", displayName: "Crowd member \($0)") }
            let sections = TranscriptSpeakerPicker.sections(label: "Speaker 1", sourceLine: nil, people: people,
                                                            currentPersonID: nil, perform: { _ in })
            let host = NSHostingView(rootView: TranscriberActionPanel(sections: sections, selectedID: nil,
                                                                      query: .constant(""), onRun: { _ in }))
            return (TranscriberActionPanelLogic.drawsLazily(sections), host.fittingSize.height)
        }
        let short = panel(60), long = panel(900)
        #expect(!short.lazy && long.lazy)
        #expect(short.height > 0 && short.height == long.height)
    }

    @Test("New person with a name someone has chooses that person, listed or not")
    func newPersonChoosesTheNamesake() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        try addCrowd(fixture)
        // This person's one meeting is deleted, so no list shows them while the name stays taken.
        let start = Date(timeIntervalSince1970: 1_774_100_000)
        let gone = try fixture.store.insertMeeting(
            title: "Synthetic deleted meeting", calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(80),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil)
        try fixture.store.attachMeetingParticipant(meetingID: gone, participant: MeetingParticipantDraft(
            participantIdentifier: "synthetic-gone", displayName: "Orla Fenwick", emailAddress: nil))
        try fixture.store.deleteMeeting(id: gone)
        let model = MeetingSpeakerNamesModel(meetingID: fixture.meetingID, databaseURL: fixture.databaseURL)
        await model.reload()
        #expect(!model.people.contains { $0.displayName == "Orla Fenwick" })
        for (typed, name) in [("ZED telodo ", "Zéd Telodo"), ("Orla Fenwick", "Orla Fenwick")] {
            let before = try fixture.store.meetingPeople(named: name).count
            let writer = TranscriptSpeakerPickWriter(model: model, transcript: "") { _ in true }
            let saved = try await writer.save(pick(.newPerson), newName: typed)
            #expect(saved.message == "Every line of Speaker 1 is now \(name)")
            #expect(model.displayName(for: "Speaker 1") == name)
            #expect(try fixture.store.meetingPeople(named: name).count == before)
        }
    }

    @Test("a name the store refuses is never reported as saved, and a split line gets its speaker back")
    func failedSaveSaysSo() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let model = MeetingSpeakerNamesModel(meetingID: fixture.meetingID, databaseURL: fixture.databaseURL)
        await model.reload()
        let original = "[10:00:00] Speaker 1: Hello.\n[10:00:05] Speaker 1: Agenda."
        var stored = original
        let writer = TranscriptSpeakerPickWriter(model: model, transcript: original) { stored = $0; return true }
        let mira = TranscriptSpeakerPick.Target.person(id: fixture.miraID, name: "Mira Quillet")
        // While the store works, both scopes save and Undo takes them back.
        let whole = try await writer.save(pick(mira))
        #expect(whole.message == "Every line of Speaker 1 is now Mira Quillet")
        // Clear name takes the person off, and its Undo assigns the same person again.
        let cleared = try await writer.save(pick(.clear))
        #expect(cleared.message == TranscriptSpeakerPicker.clearedMessage)
        #expect(model.assignedPersonID(for: "Speaker 1") == nil)
        #expect(await writer.undo(cleared))
        #expect(model.displayName(for: "Speaker 1") == "Mira Quillet")
        let line = try await writer.save(pick(mira, line: 1))
        #expect(line.label == "Speaker 2" && stored.hasSuffix("Speaker 2: Agenda."))
        // A meeting that records again refuses the text, and the line then keeps its name too.
        let refused = TranscriptSpeakerPickWriter(model: model, transcript: original) { _ in false }
        #expect(await !refused.undo(line))
        #expect(model.displayName(for: "Speaker 2") == "Mira Quillet")
        #expect(TranscriptSpeakerPickWriter.undoFailure(status: .recording) == TranscriptSpeakerPickWriter.undoWhileRecordingMessage)
        #expect(TranscriptSpeakerPickWriter.undoFailure(status: .completed) == TranscriptSpeakerPickWriter.undoFailedMessage)
        #expect(await writer.undo(line))
        #expect(stored == original)
        // A word corrected before Undo stays, and only the label goes back.
        let careful = TranscriptSpeakerPickWriter(model: model, transcript: original, storedTranscript: { stored }) { stored = $0; return true }
        let corrected = try await careful.save(pick(mira, line: 1))
        stored = stored.replacingOccurrences(of: "Agenda.", with: "The agenda.")
        #expect(await careful.undo(corrected))
        #expect(stored == original.replacingOccurrences(of: "Agenda.", with: "The agenda."))
        // Without the split line there is nothing to take back, and the page says so.
        let gone = try await careful.save(pick(mira, line: 1))
        stored = "[10:00:00] Speaker 1: Hello."
        #expect(await !careful.undo(gone))
        #expect(stored == "[10:00:00] Speaker 1: Hello.")
        #expect(await model.clear(label: gone.label))
        stored = original
        // The store refuses the text while the meeting records again. The line keeps its name then.
        let running = try await careful.save(pick(mira, line: 1))
        let busy = TranscriptSpeakerPickWriter(model: model, transcript: original, storedTranscript: { stored }) { _ in false }
        #expect(await !busy.undo(running))
        #expect(model.displayName(for: running.label) == "Mira Quillet")
        #expect(await careful.undo(running))
        #expect(stored == original)
        // A pick from before a resume keeps the part recorded since. Another line in its place is left alone.
        let resumed = original + "\n\n— Resumed —\n\n[11:00:00] Speaker 1: Later."
        stored = resumed
        let late = try await careful.save(pick(mira, line: 1))
        #expect(stored == resumed.replacingOccurrences(of: "Speaker 1: Agenda.", with: "Speaker 2: Agenda."))
        #expect(await careful.undo(late))
        stored = "[10:00:00] Speaker 1: Hello.\n[10:00:09] Speaker 1: Other."
        do throws(TranscriptSpeakerPickWriter.Failure) {
            _ = try await careful.save(pick(mira, line: 1))
            Issue.record("another line got the name")
        } catch {
            #expect(error == .lineNotFound)
        }
        stored = original
        try refuseNames(fixture)
        // A refused Undo says so and the name stays.
        #expect(await !writer.undo(whole))
        #expect(model.displayName(for: "Speaker 1") == "Mira Quillet")
        for target in [mira, .newPerson, .clear] {
            for row in target == .clear ? [nil] : [nil, 1] {
                do throws(TranscriptSpeakerPickWriter.Failure) {
                    let saved = try await writer.save(pick(target, line: row), newName: "Mira Quillet")
                    Issue.record("reported: \(saved.message)")
                } catch {
                    #expect(error == .notSaved)
                }
                #expect(stored == original, "the line kept its new label without a name")
            }
        }
        // A transcript that could not be stored names nobody either.
        let stuck = TranscriptSpeakerPickWriter(model: model, transcript: original) { _ in false }
        do throws(TranscriptSpeakerPickWriter.Failure) {
            _ = try await stuck.save(pick(mira, line: 1))
            Issue.record("a split that was not stored was reported as saved")
        } catch {
            #expect(error == .notSaved)
        }
    }

    @Test("two people with one name ask for a choice in the list")
    func newPersonWithTwoNamesakes() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        for index in 0..<2 {
            try fixture.store.attachMeetingParticipant(meetingID: fixture.meetingID, participant: MeetingParticipantDraft(
                participantIdentifier: "twin-\(index)", displayName: "Nova Quilt", emailAddress: "nova\(index)@example.test"))
        }
        let model = MeetingSpeakerNamesModel(meetingID: fixture.meetingID, databaseURL: fixture.databaseURL)
        await model.reload()
        try #require(try fixture.store.meetingPeople(named: "nova quilt").count == 2)
        let writer = TranscriptSpeakerPickWriter(model: model, transcript: "") { _ in true }
        do throws(TranscriptSpeakerPickWriter.Failure) {
            _ = try await writer.save(pick(.newPerson), newName: "nova quilt")
            Issue.record("one of two namesakes was chosen without asking")
        } catch {
            #expect(error == .severalNamesakes)
        }
    }

    @Test("an address, a number or a speaker label is refused before any write")
    func addRefusesNamesThatAreNotNames() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let model = MeetingSpeakerNamesModel(meetingID: fixture.meetingID, databaseURL: fixture.databaseURL)
        let before = try people(fixture)
        for text in ["nova@example.test", "+31 6 1234 5678", "Speaker 2", "Others"] {
            do {
                try await model.addPerson(label: "Speaker 1", name: text)
                Issue.record("\(text) was added")
            } catch {
                #expect(error is SpeakerNameLayer.NewPersonNameProblem, "\(text) threw \(error)")
            }
        }
        do {
            try await model.addPerson(label: "Speaker 1", name: "   ")
            Issue.record("a blank name was added")
        } catch {
            #expect(error as? MeetingSpeakerNamesError == .blankName)
        }
        // A label that is not a numbered speaker is never named.
        for label in ["You", "Others", "Local speaker", "Unknown speaker"] {
            do {
                try await model.addPerson(label: label, name: "Nova Quilt")
                Issue.record("\(label) was named")
            } catch {
                #expect(error as? MeetingSpeakerNamesError == .unnameableLabel, "\(label) threw \(error)")
            }
        }
        #expect(try people(fixture) == before)
        #expect(try fixture.store.speakerAssignments(meetingID: fixture.meetingID).isEmpty)
    }

    @Test("a failed add returns the error line and a good one returns none")
    func performAddReportsFailures() async {
        var seen: [String] = []
        let ok = await Picker.performAdd(name: "Nova") { seen.append($0) }
        #expect(ok == nil && seen == ["Nova"])
        let taken = await Picker.performAdd(name: "Nova") { _ in throw DictationStoreError.personNameTaken }
        #expect(taken == Picker.addFailureMessage(DictationStoreError.personNameTaken))
        #expect(taken?.isEmpty == false)
        let other = await Picker.performAdd(name: "Nova") { _ in throw SpeakerNameLayer.NewPersonNameProblem.identifier }
        #expect(other == Picker.addFailureMessage(SpeakerNameLayer.NewPersonNameProblem.identifier))
        #expect(other?.isEmpty == false)
        // A taken name says so, and any other failure says the person could not be added.
        #expect(taken != other)
    }

    // MARK: - The picker as a whole

    @Test("typing a new name and pressing Return adds it, and never before its rows have landed")
    func returnAddsANewName() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let calls = Calls()
        let hosted = try host(fixture, calls: calls, add: { calls.added.append($0) })
        defer { hosted.close() }
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the first read did not land")
        hosted.type("  Nova Quilt ")
        let typed = hosted.capture()
        hosted.pressReturn()
        #expect(calls.added.isEmpty && calls.chosen.isEmpty, "Return chose from rows that answer the earlier text")
        #expect(await waitForRows(hosted, leaving: typed), "the rows for the typed name did not land")
        hosted.pressReturn()
        #expect(await waitUntil { !calls.added.isEmpty }, "Return did not add the typed name")
        #expect(calls.added == ["Nova Quilt"])
        #expect(calls.chosen.isEmpty)
    }

    @Test("Down moves from the matching person to the Add row, and Return on each picks that one")
    func arrowReachesTheAddRowInThePicker() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let calls = Calls()
        let hosted = try host(fixture, calls: calls, add: { calls.added.append($0) })
        defer { hosted.close() }
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the first read did not land")
        hosted.type("Mira")
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the rows for the typed name did not land")
        hosted.pressReturn()
        #expect(calls.chosen == [fixture.miraID] && calls.added.isEmpty)
        hosted.pressDown()
        hosted.pressReturn()
        #expect(await waitUntil { !calls.added.isEmpty }, "Return on the Add row did not add the name")
        #expect(calls.added == ["Mira"])
    }

    @Test("a click on the Add row adds the name, and a click on a person picks them")
    func clickChoosesTheRow() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let calls = Calls()
        let hosted = try host(fixture, calls: calls, add: { calls.added.append($0) })
        defer { hosted.close() }
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the first read did not land")
        hosted.type("Mira")
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the rows for the typed name did not land")
        // The Add row is the lower of the two rows, so a click that lands on a person comes first.
        #expect(await hosted.clickDownTheList(x: 100) { !calls.chosen.isEmpty })
        #expect(calls.chosen == [fixture.miraID] && calls.added.isEmpty)
        #expect(await hosted.clickDownTheList(x: 100) { !calls.added.isEmpty })
        #expect(calls.added.first == "Mira")
    }

    @Test("a name that already exists never offers the row, whatever the case")
    func existingNameOffersNoRow() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let calls = Calls()
        let hosted = try host(fixture, calls: calls, add: { calls.added.append($0) })
        defer { hosted.close() }
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the first read did not land")
        hosted.type("mira QUILLET")
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the rows for the typed name did not land")
        hosted.pressDown()
        hosted.pressDown()
        hosted.pressReturn()
        await settle(200)
        #expect(calls.added.isEmpty)
        #expect(calls.chosen == [fixture.miraID])
    }

    @Test("an empty query keeps the picker as it was: no row, and Return picks a person")
    func emptyQueryIsUnchanged() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let withAdd = Calls()
        let withoutAdd = Calls()
        let first = try host(fixture, calls: withAdd, add: { withAdd.added.append($0) })
        defer { first.close() }
        let second = try host(fixture, calls: withoutAdd, add: nil)
        defer { second.close() }
        let (loadingFirst, loadingSecond) = (first.capture(), second.capture())
        #expect(await waitForRows(first, leaving: loadingFirst), "the first read did not land")
        #expect(await waitForRows(second, leaving: loadingSecond), "the first read did not land")
        // The same pixels with and without the way to add, so the approved picture does not move.
        let pictureWith = try #require(first.capture())
        let pictureWithout = try #require(second.capture())
        #expect(pictureWith == pictureWithout)
        first.pressDown()
        first.pressDown()
        first.pressDown()
        first.pressReturn()
        await settle(200)
        #expect(withAdd.added.isEmpty)
        #expect(withAdd.chosen.count == 1)
    }

    @Test("a failed add keeps the picker open, shows an error and allows another try")
    func failedAddStaysOpen() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let calls = Calls()
        let hosted = try host(fixture, calls: calls, add: { name in
            calls.added.append(name)
            throw DictationStoreError.personNameTaken
        })
        defer { hosted.close() }
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the first read did not land")
        hosted.type("Nova Quilt")
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the rows for the typed name did not land")
        let before = try #require(hosted.capture())
        hosted.pressReturn()
        // The add runs in its own task, so the error line is drawn a turn after the add returns.
        #expect(await waitUntil { !calls.added.isEmpty && hosted.capture() != before }, "no error line showed")
        let after = try #require(hosted.capture())
        #expect(calls.added == ["Nova Quilt"])
        #expect(calls.chosen.isEmpty && calls.cancels == 0)
        #expect(before != after, "no error line showed")
        hosted.pressReturn()
        // The retry clears the line and draws it again once the add returns, so typing starts
        // only after the picker has settled on the second failure.
        #expect(await waitUntil { calls.added.count == 2 && hosted.capture() == after }, "the retry did not finish")
        #expect(calls.added == ["Nova Quilt", "Nova Quilt"])
        // Typing on and back clears the error line, so the picture is the one from before the failure.
        hosted.type("Nova Quilti")
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the rows for the typed name did not land")
        hosted.type("Nova Quilt")
        #expect(await waitUntil { hosted.capture() == before }, "the error line stayed after typing")
    }

    @Test("without a way to add, a new name gets no row and Return does nothing")
    func noAddClosureNoRow() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let calls = Calls()
        let hosted = try host(fixture, calls: calls, add: nil)
        defer { hosted.close() }
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the first read did not land")
        let empty = try #require(hosted.capture())
        hosted.type("Nova Quilt")
        #expect(await waitForRows(hosted, leaving: hosted.capture()), "the rows for the typed name did not land")
        hosted.pressReturn()
        await settle(200)
        #expect(calls.chosen.isEmpty && calls.added.isEmpty)
        // The no-match message, not an Add row, fills the list.
        let typed = try #require(hosted.capture())
        #expect(typed != empty)
        let withAdd = try host(fixture, calls: Calls(), add: { _ in })
        defer { withAdd.close() }
        #expect(await waitForRows(withAdd, leaving: withAdd.capture()), "the first read did not land")
        withAdd.type("Nova Quilt")
        #expect(await waitForRows(withAdd, leaving: withAdd.capture()), "the rows for the typed name did not land")
        #expect(withAdd.capture() != typed, "the picture is the same with and without a way to add")
        #expect(!(await hosted.clickDownTheList(x: 100) { !calls.added.isEmpty && false }))
        #expect(calls.added.isEmpty)
    }

    @Test("a refused name draws the same list as a name with no match and no row")
    func refusedNameDrawsNoRow() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let withAdd = Calls()
        let withoutAdd = Calls()
        let first = try host(fixture, calls: withAdd, add: { withAdd.added.append($0) })
        defer { first.close() }
        let second = try host(fixture, calls: withoutAdd, add: nil)
        defer { second.close() }
        let (loadingFirst, loadingSecond) = (first.capture(), second.capture())
        #expect(await waitForRows(first, leaving: loadingFirst), "the first read did not land")
        #expect(await waitForRows(second, leaving: loadingSecond), "the first read did not land")
        first.type("Speaker 1")
        second.type("Speaker 1")
        let (typedFirst, typedSecond) = (first.capture(), second.capture())
        #expect(await waitForRows(first, leaving: typedFirst), "the rows for the typed name did not land")
        #expect(await waitForRows(second, leaving: typedSecond), "the rows for the typed name did not land")
        #expect(first.capture() == second.capture())
        first.pressReturn()
        await settle(200)
        #expect(withAdd.added.isEmpty)
    }
}
