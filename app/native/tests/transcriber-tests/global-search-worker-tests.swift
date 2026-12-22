// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Worker Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Global search source validation")
struct GlobalSearchWorkerTests {
    @Test("Read-only search stores cannot create missing databases or mutate existing history")
    func readOnlyStores() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("search-readonly-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("transcriber.db")
        #expect(throws: (any Error).self) { try DictationStore(databaseURL: url, readOnly: true).dictation(id: 1) }
        #expect(throws: (any Error).self) { try MeetingChatStore(databaseURL: url, readOnly: true).turns(sessionID: UUID()) }
        #expect(!FileManager.default.fileExists(atPath: root.path))
        let writer = DictationStore(databaseURL: url)
        try writer.migrateIfNeeded()
        let id = try writer.insertDictation(text: "orchid", durationSeconds: 1, startedAt: Date(), endedAt: Date())
        let reader = DictationStore(databaseURL: url, readOnly: true)
        #expect(try reader.dictation(id: id)?.rawText == "orchid")
        #expect(throws: (any Error).self) { try reader.deleteDictation(id: id) }
        #expect(throws: (any Error).self) {
            try MeetingChatStore(databaseURL: url, readOnly: true).createSession(scope: .init(), title: "Must not save")
        }
        #expect(try writer.dictation(id: id) != nil)
    }

    @Test("Removing a warm main database fails closed and recovers after restoration")
    func mainDatabaseAvailability() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("search-main-availability-\(UUID())")
        let mainRoot = root.appendingPathComponent("main")
        try FileManager.default.createDirectory(at: mainRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = mainRoot.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        _ = try store.insertDictation(text: "orchid dictation", durationSeconds: 1, startedAt: Date(), endedAt: Date())
        let worker = GlobalSearchWorker(databaseURL: url)
        let healthy = try await worker.searchResponse(.init(text: "orchid"))
        let dictation = try #require(healthy.results.first { $0.kind == .dictation })
        let backup = root.appendingPathComponent("main-backup")
        try FileManager.default.moveItem(at: mainRoot, to: backup)
        let partial = try await worker.searchResponse(.init(text: "orchid"))
        #expect(partial.results.isEmpty)
        #expect(partial.unavailableKinds == Set(GlobalSearchKind.allCases))
        guard case .unavailable = try await worker.resolveDestination(for: dictation) else {
            Issue.record("Missing database must not read an old connection or report a deleted record"); return
        }
        #expect(!FileManager.default.fileExists(atPath: mainRoot.path))
        try FileManager.default.moveItem(at: backup, to: mainRoot)
        let recovered = try await worker.searchResponse(.init(text: "orchid"))
        #expect(recovered.unavailableKinds.isEmpty)
        #expect(Set(recovered.results.map(\.id)) == Set(healthy.results.map(\.id)))
    }

    @Test("Opening a result rechecks deletion rather than trusting its snippet")
    func deletedDestination() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("search-open-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        let id = try store.insertMeeting(title: "Orchid review", calendarEventID: nil,
            startTime: Date(), endTime: Date(), rawTranscript: "Notes", formattedNotes: "Notes",
            micAudioPath: nil, systemAudioPath: nil)
        let worker = GlobalSearchWorker(databaseURL: url)
        let hit = try #require(try await worker.search(.init(text: "orchid")).first)
        guard case .meeting(let meeting) = try await worker.destination(for: hit) else {
            Issue.record("Expected meeting destination"); return
        }
        #expect(meeting.id == id)
        let before = try await worker.changeToken()
        #expect(try await worker.changeToken() == before)
        try store.deleteMeeting(id: id)
        #expect(try await worker.changeToken() != before)
        #expect(try await worker.destination(for: hit) == nil)
    }

    @Test("Meeting edits and deletions invalidate derived Chat search hits")
    func changedChatEvidence() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("global-worker-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        let id = try store.insertMeeting(title: "Planning", calendarEventID: nil,
            startTime: Date(), endTime: Date(), rawTranscript: "Ship Friday", formattedNotes: "Friday",
            micAudioPath: nil, systemAudioPath: nil)
        let chat = MeetingChatStore(databaseURL: url)
        let session = try chat.createSession(scope: .init(), title: "Launch")
        let turn = try chat.beginTurn(sessionID: session.id, question: "When?", scope: .init(), provider: "test", model: "test")
        let source = try #require(chat.sourceSnapshots(scope: .init()).first { $0.meetingID == id })
        let deps = [MeetingChatDependency(meetingID: id, revision: source.revision)]
        #expect(try chat.finishTurn(turnID: turn.id, answer: "Orchid Friday", citations: [], dependencies: deps))
        let worker = GlobalSearchWorker(databaseURL: url)
        #expect(try await worker.search(.init(text: "orchid", kinds: [.chat])).count == 1)
        try store.updateMeetingTranscript(id: id, rawTranscript: "Ship Monday instead")
        #expect(try await worker.search(.init(text: "orchid", kinds: [.chat])).isEmpty)
        try store.deleteMeeting(id: id)
        #expect(try await worker.search(.init(text: "orchid", kinds: [.chat])).isEmpty)
    }

    @Test("Deleting one Chat source preserves unrelated and subsequent searchable turns")
    func survivingChatTurns() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("search-chat-survivors-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        let chat = MeetingChatStore(databaseURL: url)
        let session = try chat.createSession(scope: .init(), title: "Planning")
        var meetingIDs: [Int64] = []
        for text in ["Orchid", "Marigold"] {
            let id = try store.insertMeeting(title: text, calendarEventID: nil,
                startTime: Date(), endTime: Date(), rawTranscript: text, formattedNotes: text,
                micAudioPath: nil, systemAudioPath: nil)
            meetingIDs.append(id)
            let turn = try chat.beginTurn(sessionID: session.id, question: "Discuss this meeting",
                scope: .init(), provider: "test", model: "test")
            let source = try #require(chat.sourceSnapshots(scope: .init()).first { $0.meetingID == id })
            #expect(try chat.finishTurn(turnID: turn.id, answer: text, citations: [],
                dependencies: [.init(meetingID: id, revision: source.revision)]))
        }
        let worker = GlobalSearchWorker(databaseURL: url)
        let hit = try #require(try await worker.search(.init(text: "marigold", kinds: [.chat])).first)
        try store.deleteMeeting(id: meetingIDs[0])
        #expect(try await worker.search(.init(text: "orchid", kinds: [.chat])).isEmpty)
        #expect(try await worker.search(.init(text: "marigold", kinds: [.chat])).count == 1)
        guard case .chat(let destination) = try await worker.destination(for: hit) else {
            Issue.record("Surviving conversation should open"); return
        }
        #expect(destination == session.id)
        let later = try chat.beginTurn(sessionID: session.id, question: "Next steps", scope: .init(), provider: "test", model: "test")
        #expect(try chat.finishTurn(turnID: later.id, answer: "Sunflower", citations: [], dependencies: []))
        #expect(try await worker.search(.init(text: "sunflower", kinds: [.chat])).count == 1)
        // A stale surviving answer is still rejected; deleted turns are the only exclusion.
        try store.updateMeetingTranscript(id: meetingIDs[1], rawTranscript: "Changed evidence")
        #expect(try await worker.search(.init(text: "marigold", kinds: [.chat])).isEmpty)
        #expect(try await worker.destination(for: hit) == nil)
    }
}
