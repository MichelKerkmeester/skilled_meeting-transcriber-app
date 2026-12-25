// ───────────────────────────────────────────────────────────────
// MODULE: Main Thread Reads Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
@testable import TranscriberApp
@testable import TranscriberCore

/// Every test body runs without a pause, so no other suite on the main actor can take the one
/// shared connection halfway.
@MainActor
@Suite("Main thread reads", .serialized)
struct MainThreadReadsTests {
    private func makeStore() throws -> DictationStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-main-reads-\(UUID().uuidString).db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        return store
    }

    @discardableResult
    private func addMeeting(_ title: String, to store: DictationStore) throws -> Int64 {
        let start = Date(timeIntervalSince1970: 1_784_092_800)
        return try store.insertMeeting(
            title: title, calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(60),
            rawTranscript: "Synthetic transcript", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
    }

    private func opened(_ store: DictationStore) -> Int {
        PerformanceCounters.value(.mainThreadConnection, scope: store.resolvedDatabaseURL.path)
    }

    /// Every library read `syncAppState` does, and the one a row outside the list does.
    private func readAll(_ store: DictationStore, meeting id: Int64) throws {
        _ = try store.timelineEntries()
        _ = try store.recentDictations()
        _ = try store.dictationTargetApplications()
        _ = try store.timelineTargetApplications()
        _ = try store.recentMeetings(limit: 200)
        _ = try store.folderMeetingRows()
        _ = try store.browserParticipants()
        _ = try store.meetingCounts()
        _ = try store.listFolders()
        _ = try store.meeting(id: id)
        _ = try MeetingChatStore(databaseURL: store.resolvedDatabaseURL).sourceMutationVersion()
    }

    @Test("a kept library opens one connection for all reads of a refresh")
    func keptLibraryOpensOnce() throws {
        let store = try makeStore()
        let id = try addMeeting("One", to: store)
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        defer { MainThreadReads.shared.stop() }

        let before = opened(store)
        try readAll(store, meeting: id)
        #expect(opened(store) == before + 1)
        try readAll(store, meeting: id)
        #expect(opened(store) == before + 1)
    }

    @Test("a library nobody keeps opens a connection for each read")
    func otherLibraryOpensItsOwn() throws {
        let store = try makeStore()
        let id = try addMeeting("One", to: store)
        let before = opened(store)
        _ = try store.meeting(id: id)
        _ = try store.meeting(id: id)
        #expect(opened(store) == before + 2)
    }

    @Test("a read sees what another connection saved just before")
    func readsLatestWrite() throws {
        let store = try makeStore()
        let id = try addMeeting("Before", to: store)
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        defer { MainThreadReads.shared.stop() }
        #expect(try store.meeting(id: id)?.title == "Before")

        try DictationStore(databaseURL: store.resolvedDatabaseURL).updateMeetingTitle(id: id, title: "After")
        #expect(try store.meeting(id: id)?.title == "After")
    }

    @Test("a library put in place of the old file is read instead of it")
    func readsReplacedFile() throws {
        let store = try makeStore()
        try addMeeting("Old library", to: store)
        let replacement = try makeStore()
        try addMeeting("New library", to: replacement)
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        defer { MainThreadReads.shared.stop() }
        #expect(try store.recentMeetings(limit: 5).map(\.title) == ["Old library"])

        for suffix in ["", "-wal", "-shm"] {
            try? FileManager.default.removeItem(atPath: store.resolvedDatabaseURL.path + suffix)
        }
        try FileManager.default.moveItem(at: replacement.resolvedDatabaseURL, to: store.resolvedDatabaseURL)
        #expect(try store.recentMeetings(limit: 5).map(\.title) == ["New library"])
    }

    @Test("a transaction a read left open does not freeze later reads")
    func dropsOpenTransaction() throws {
        let store = try makeStore()
        let id = try addMeeting("Before", to: store)
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        defer { MainThreadReads.shared.stop() }
        try store.withReadDatabase { db in
            #expect(sqlite3_exec(db, "BEGIN; SELECT COUNT(*) FROM meetings", nil, nil, nil) == SQLITE_OK)
        }
        try store.updateMeetingTitle(id: id, title: "After")
        #expect(try store.meeting(id: id)?.title == "After")
    }

    @Test("the kept connection refuses a write")
    func refusesWrites() throws {
        let store = try makeStore()
        let id = try addMeeting("Kept", to: store)
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        defer { MainThreadReads.shared.stop() }
        let status = try store.withReadDatabase { sqlite3_exec($0, "DELETE FROM meetings", nil, nil, nil) }
        #expect(status == SQLITE_READONLY)
        #expect(try store.meeting(id: id) != nil)
    }

    @Test("stopping leaves no unsaved log behind and reads go on")
    func stopFoldsTheLog() throws {
        let store = try makeStore()
        let id = try addMeeting("Before", to: store)
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        _ = try store.meeting(id: id)
        try store.updateMeetingTitle(id: id, title: "After")
        MainThreadReads.shared.stop()

        // macOS keeps the log file itself and empties it when the last connection closes.
        let log = try? FileManager.default.attributesOfItem(atPath: store.resolvedDatabaseURL.path + "-wal")
        #expect((log?[.size] as? Int ?? 0) == 0)
        #expect(try store.meeting(id: id)?.title == "After")
    }

    @Test("a second refresh and opening a subfolder open no connection")
    func controllerRefreshOpensNone() throws {
        let store = try makeStore()
        let parent = try store.createFolder(name: "Parent")
        let child = try store.createFolder(name: "Child", parentID: parent)
        let inParent = try addMeeting("In parent", to: store)
        try store.moveMeeting(id: inParent, toFolder: parent)
        try store.moveMeeting(id: addMeeting("In child", to: store), toFolder: child)
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-main-reads-support-\(UUID().uuidString)", isDirectory: true)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: FileManager.default.temporaryDirectory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: support))
        defer {
            MainThreadReads.shared.stop()
            try? FileManager.default.removeItem(at: support)
        }
        // The app does this in `start()`, which has far more side effects than this test wants.
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        _ = controller.meetingChatCoordinator
        controller.syncAppState()

        let before = opened(store)
        controller.syncAppState()
        #expect(opened(store) == before)
        controller.showMeetingsHome(folderID: child)
        #expect(controller.appState.meetingRows.map(\.title) == ["In child"])
        // The column beside it still shows the parent's meeting, which this list left out.
        #expect(controller.meeting(id: inParent)?.title == "In parent")
        #expect(opened(store) == before)
    }

    @Test("the reads behind opening a meeting use the kept connection and see later writes")
    func openingReadsUseKeptConnection() throws {
        let store = try makeStore()
        let start = Date(timeIntervalSince1970: 1_784_092_800)
        let transcript = "[00:00:01] Speaker 1: invented first line\n[00:00:02] Speaker 2: invented second line"
        let rootID = try store.insertMeeting(
            title: "Root", calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(120),
            rawTranscript: transcript, formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
        let plainID = try store.insertMeeting(
            title: "Plain", calendarEventID: nil, startTime: start.addingTimeInterval(7_200),
            endTime: start.addingTimeInterval(7_320),
            rawTranscript: transcript, formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
        let meetingID = try store.insertMeeting(
            title: "Main", calendarEventID: nil, startTime: start.addingTimeInterval(3_600),
            endTime: start.addingTimeInterval(3_720),
            rawTranscript: transcript, formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: "/invented/main.wav")
        let childID = try store.createLiveMeeting(
            title: "Follow-up", calendarEventID: nil, startTime: start.addingTimeInterval(5_400),
            followUpToID: rootID)
        try store.addSessionRecording(meetingID: meetingID, path: "/invented/extra-one.wav", hasNoText: false)
        try store.addSessionRecording(meetingID: rootID, path: "/invented/root-extra.wav", hasNoText: false)
        try store.addSessionRecording(meetingID: meetingID, path: "/invented/extra-two.wav", hasNoText: false)
        try store.addSessionRecording(meetingID: meetingID, path: "/invented/no-text.wav")
        let personID = try store.confirmSpeakerAsNewPerson(
            meetingID: meetingID, route: .system, label: "Speaker 1", name: "Invented Person")
        var vector = [Float](repeating: 0, count: SpeakerVoiceprintModel.dimension)
        vector[0] = 0.25
        try store.insertSpeakerVoiceprints([
            SpeakerVoiceprint(
                meetingID: meetingID, route: .system, speakerLabel: "Speaker 1", speakerKey: "system:1",
                personID: personID, confirmed: true, embedding: vector,
                modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: 12)
        ])
        let meeting = try #require(try store.meeting(id: meetingID))
        let rootMeeting = try #require(try store.meeting(id: rootID))

        // The answers a fresh connection gives, before any kept connection exists.
        let expectedNavigation = try store.meetingThreadNavigation(containing: childID)
        let expectedNames = try store.speakerDisplayNames(meetingID: meetingID)
        let expectedPrints = try store.speakerVoiceprints(meetingID: meetingID)
        let expectedSessions = try store.sessionRecordings(meetingID: meetingID)
        let expectedUntranscribed = try store.untranscribedRecordings(meetingID: meetingID)
        let expectedHoldsMain = try store.recordingHoldsTranscript(of: meeting)
        let expectedHoldsRoot = try store.recordingHoldsTranscript(of: rootMeeting)
        let expectedRecordedMain = try store.recordedSession(
            meetingID: meetingID, path: "/invented/main.wav", transcript: transcript)
        let expectedRecordedRoot = try store.recordedSession(
            meetingID: rootID, path: "/invented/root-extra.wav", transcript: transcript)
        let expectedRecordedPlain = try store.recordedSession(
            meetingID: plainID, path: "/invented/plain.wav", transcript: transcript)

        #expect(expectedNavigation == MeetingThreadNavigation(predecessorID: rootID, successorIDs: [], count: 2))
        #expect(expectedNames == ["Speaker 1": "Invented Person"])
        #expect(expectedPrints.map(\.speakerLabel) == ["Speaker 1"])
        #expect(expectedSessions == ["/invented/extra-one.wav", "/invented/extra-two.wav", "/invented/no-text.wav"])
        #expect(expectedUntranscribed == ["/invented/no-text.wav"])
        #expect(expectedHoldsMain)
        #expect(!expectedHoldsRoot)
        #expect(expectedRecordedMain == .at(0))
        #expect(expectedRecordedRoot == .unknown)
        #expect(expectedRecordedPlain == .at(0))

        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        defer { MainThreadReads.shared.stop() }

        // The first round opens the kept connection. Every read in it, recordedSession and
        // recordingHoldsTranscript included, must share that one connection.
        let warmBefore = opened(store)
        _ = try store.meetingThreadNavigation(containing: childID)
        _ = try store.speakerDisplayNames(meetingID: meetingID)
        _ = try store.speakerVoiceprints(meetingID: meetingID)
        _ = try store.sessionRecordings(meetingID: meetingID)
        _ = try store.untranscribedRecordings(meetingID: meetingID)
        _ = try store.recordingHoldsTranscript(of: meeting)
        _ = try store.recordingHoldsTranscript(of: rootMeeting)
        _ = try store.recordedSession(meetingID: meetingID, path: "/invented/main.wav", transcript: transcript)
        _ = try store.recordedSession(meetingID: rootID, path: "/invented/root-extra.wav", transcript: transcript)
        _ = try store.recordedSession(meetingID: plainID, path: "/invented/plain.wav", transcript: transcript)
        #expect(opened(store) == warmBefore + 1)

        let before = opened(store)
        #expect(try store.meetingThreadNavigation(containing: childID) == expectedNavigation)
        #expect(try store.speakerDisplayNames(meetingID: meetingID) == expectedNames)
        #expect(try store.speakerVoiceprints(meetingID: meetingID) == expectedPrints)
        #expect(try store.sessionRecordings(meetingID: meetingID) == expectedSessions)
        #expect(try store.untranscribedRecordings(meetingID: meetingID) == expectedUntranscribed)
        #expect(try store.recordingHoldsTranscript(of: meeting) == expectedHoldsMain)
        #expect(try store.recordingHoldsTranscript(of: rootMeeting) == expectedHoldsRoot)
        #expect(try store.recordedSession(meetingID: meetingID, path: "/invented/main.wav", transcript: transcript) == expectedRecordedMain)
        #expect(try store.recordedSession(meetingID: rootID, path: "/invented/root-extra.wav", transcript: transcript) == expectedRecordedRoot)
        #expect(try store.recordedSession(meetingID: plainID, path: "/invented/plain.wav", transcript: transcript) == expectedRecordedPlain)
        #expect(opened(store) == before)

        // A write from another connection is seen by the next kept read, with no new connection.
        try DictationStore(databaseURL: store.resolvedDatabaseURL)
            .addSessionRecording(meetingID: plainID, path: "/invented/late.wav", hasNoText: false)
        let beforeLateRead = opened(store)
        #expect(try store.sessionRecordings(meetingID: plainID) == ["/invented/late.wav"])
        #expect(opened(store) == beforeLateRead)
    }
}
