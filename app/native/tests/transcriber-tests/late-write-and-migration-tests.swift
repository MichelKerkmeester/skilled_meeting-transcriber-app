// ───────────────────────────────────────────────────────────────
// MODULE: Late Write And Migration Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
@testable import TranscriberCore

/// Work that ends after its meeting was deleted, and migrations that every launch and every
/// command repeats while another process writes.
@Suite("Late writes and repeated migrations", .serialized)
struct LateWriteAndMigrationTests {
    private func makeStore() throws -> DictationStore {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("late-write-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: folder.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        return store
    }

    private func remove(_ store: DictationStore) {
        try? FileManager.default.removeItem(at: store.resolvedDatabaseURL.deletingLastPathComponent())
    }

    private func makeMeeting(in store: DictationStore) throws -> Int64 {
        let start = Date(timeIntervalSince1970: 1_775_000_000)
        return try store.insertMeeting(
            title: "Planning", calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(60),
            rawTranscript: "[00:00:05] Speaker 1: synthetic words", formattedNotes: "Notes", micAudioPath: nil, systemAudioPath: nil
        )
    }

    private func texts(_ sql: String, in store: DictationStore) throws -> [String] {
        try store.withChatDatabase { db in
            try MeetingChatSQL.rows(sql, db: db) { MeetingChatSQL.text($0, 0) }
        }
    }

    @Test("a summary, transcript or title that ends late never fills a deleted meeting again")
    func lateTextStaysOut() throws {
        let store = try makeStore()
        defer { remove(store) }
        let id = try makeMeeting(in: store)
        try store.deleteMeeting(id: id)

        #expect(throws: DictationStoreError.meetingNotFound(id: id)) {
            try store.updateMeetingSummary(
                id: id, title: "Late title", formattedNotes: "Late notes", selectedTemplateID: "auto",
                selectedTemplateName: "Auto", selectedTemplateKind: .auto, selectedTemplatePrompt: ""
            )
        }
        #expect(throws: DictationStoreError.meetingNotFound(id: id)) {
            try store.updateMeetingTranscriptAndSummary(
                id: id, rawTranscript: "Late words", formattedNotes: "Late notes", selectedTemplateID: "auto",
                selectedTemplateName: "Auto", selectedTemplateKind: .auto, selectedTemplatePrompt: ""
            )
        }
        #expect(throws: DictationStoreError.meetingNotFound(id: id)) {
            try store.updateMeetingNotes(id: id, formattedNotes: "Late notes")
        }
        #expect(throws: DictationStoreError.meetingNotFound(id: id)) {
            try store.completeLiveMeeting(
                id: id, title: "Late title", calendarEventID: nil, startTime: Date(), endTime: Date(),
                rawTranscript: "Late words", formattedNotes: "Late notes", micAudioPath: nil, systemAudioPath: nil
            )
        }
        try store.updateMeetingTitle(id: id, title: "Late title")

        let kept = try texts("SELECT title || '|' || raw_transcript || '|' || COALESCE(formatted_notes, '') FROM meetings", in: store)
        #expect(kept == ["Deleted Meeting||"])
    }

    @Test("a voice, a name or a person found late is not stored for a deleted meeting")
    func lateVoiceStaysOut() throws {
        let store = try makeStore()
        defer { remove(store) }
        let id = try makeMeeting(in: store)
        try store.deleteMeeting(id: id)

        var voice = [Float](repeating: 0, count: SpeakerVoiceprintModel.dimension)
        voice[0] = 1
        let stored = try store.insertSpeakerCapture(
            prints: [SpeakerVoiceprint(
                meetingID: id, route: .mixed, speakerLabel: "Speaker 1", speakerKey: "mixed:a", embedding: voice,
                modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: 20
            )],
            assignments: [SpeakerAssignment(
                meetingID: id, route: .mixed, speakerLabel: "Speaker 1", personID: "person", source: .voice, state: .suggested
            )]
        )
        try store.attachCalendarMeetingParticipants(
            meetingID: id, participants: [MeetingParticipantDraft(participantIdentifier: "calendar:a", displayName: "Person A")]
        )

        #expect(stored == 0)
        #expect(try store.speakerVoiceprints(meetingID: id).isEmpty)
        #expect(try store.speakerAssignments(meetingID: id).isEmpty)
        #expect(try texts("SELECT participant_identifier FROM meeting_participants", in: store).isEmpty)
    }

    /// The old code dropped these on every launch and command, so an edit the app saved in between
    /// was never indexed and an upsert failed without its unique index.
    @Test("a repeated migration drops no trigger or index another process relies on")
    func repeatedMigrationKeepsSchema() throws {
        let store = try makeStore()
        defer { remove(store) }
        // SQLite lists an object that was dropped and made again under a new row.
        let rows = """
            SELECT name || ':' || rowid FROM sqlite_master
            WHERE name LIKE 'meeting_chat_index_source_%' OR name LIKE 'meeting_chat_participant_%'
               OR name LIKE 'idx_%_cloud_record_name' ORDER BY name
            """
        let before = try texts(rows, in: store)
        #expect(before.count == 8)
        try store.migrateIfNeeded()
        #expect(try texts(rows, in: store) == before)
    }

    @Test("an earlier form of the index triggers is replaced once and every meeting is read again")
    func oldTriggersAreReplaced() throws {
        let store = try makeStore()
        defer { remove(store) }
        let id = try makeMeeting(in: store)
        try store.withChatDatabase { db in
            try MeetingChatSQL.execute("DELETE FROM local_migrations WHERE identifier='meeting_chat_index_triggers_v2'", db: db)
            try MeetingChatSQL.execute("DROP TRIGGER meeting_chat_index_source_edited", db: db)
            try MeetingChatSQL.execute("DELETE FROM meeting_chat_dirty_sources", db: db)
        }
        try store.migrateIfNeeded()
        #expect(try texts("SELECT meeting_id FROM meeting_chat_dirty_sources", in: store) == ["\(id)"])

        try store.withChatDatabase { try MeetingChatSQL.execute("DELETE FROM meeting_chat_dirty_sources", db: $0) }
        try store.updateMeetingTitle(id: id, title: "Renamed")
        #expect(try texts("SELECT meeting_id FROM meeting_chat_dirty_sources", in: store) == ["\(id)"])
    }

    @Test("a repeated migration leaves people and the chat index alone")
    func repeatedMigrationKeepsPeople() throws {
        let store = try makeStore()
        defer { remove(store) }
        let id = try makeMeeting(in: store)
        // A person picked by hand can carry the identifier an invitation gave them.
        try store.attachMeetingParticipant(
            meetingID: id, participant: MeetingParticipantDraft(participantIdentifier: "calendar:a", displayName: "Person A")
        )
        try store.withChatDatabase { try MeetingChatSQL.execute("DELETE FROM meeting_chat_dirty_sources", db: $0) }
        try store.migrateIfNeeded()
        #expect(try texts("SELECT source FROM meeting_participants", in: store) == ["manual"])
        #expect(try texts("SELECT meeting_id FROM meeting_chat_dirty_sources", in: store).isEmpty)
    }

    /// Fails on the old code in every time zone but UTC: it counted UTC days.
    @Test("a dictation just after midnight counts for that day in the streak")
    func streakCountsLocalDays() throws {
        let store = try makeStore()
        defer { remove(store) }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        for back in 0..<3 {
            let day = try #require(calendar.date(byAdding: .day, value: -back, to: today))
            // Early on the even days and late on the odd one, so a shift by the zone tears the row apart.
            let time = try #require(calendar.date(bySettingHour: back % 2 == 0 ? 0 : 23, minute: 30, second: 0, of: day))
            _ = try store.insertDictation(text: "synthetic words", durationSeconds: 2, startedAt: time, endedAt: time.addingTimeInterval(2))
        }
        let stats = try store.dictationStats()
        #expect(stats.currentStreakDays == 3)
        #expect(stats.longestStreakDays == 3)
    }
}
