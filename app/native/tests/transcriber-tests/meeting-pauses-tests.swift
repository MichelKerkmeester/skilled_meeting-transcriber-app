// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Pauses Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

/// The clock times of lines after a pause, and the way back into the recording.
@Suite("Meeting pauses")
struct MeetingPausesTests {
    /// Noon in the zone of this Mac, so no test runs across midnight.
    private static let noon = Calendar(identifier: .gregorian)
        .date(from: DateComponents(year: 2026, month: 3, day: 4, hour: 12))!
    /// Ten minutes recorded, twenty paused.
    private static let one = [MeetingPause(at: 600, seconds: 1200)]
    /// Ten more recorded, then five paused.
    private static let two = one + [MeetingPause(at: 1200, seconds: 300)]

    private static func clock(_ seconds: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: noon.addingTimeInterval(seconds))
    }

    private static func line(_ start: TimeInterval, _ text: String) -> SpeechSegment {
        SpeechSegment(start: start, end: start + 1, text: text)
    }

    private static func offsets(of transcript: String, pauses: MeetingPauses) -> [TimeInterval?] {
        TranscriptTurns.turns(from: transcript).map {
            TranscriptPlayback.offset(lineTime: $0.timestamp ?? "", meetingStart: noon, pauses: pauses,
                                      recordingDuration: .infinity, calendar: .current)
        }
    }

    private func makeStore() throws -> DictationStore {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("meeting-pauses-\(UUID().uuidString).db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        return store
    }

    private func insert(_ store: DictationStore, transcript: String = "First part", pauses: MeetingPauses) throws -> Int64 {
        try store.insertMeeting(
            title: "Fixture", calendarEventID: nil, startTime: Self.noon, endTime: Self.noon.addingTimeInterval(3600),
            rawTranscript: transcript, formattedNotes: "Notes", micAudioPath: nil, systemAudioPath: nil, pauses: pauses
        )
    }

    private func complete(_ id: Int64, in store: DictationStore, session: MeetingPausedSession?) throws {
        try store.completeLiveMeeting(
            id: id, title: "Fixture", calendarEventID: nil, startTime: Self.noon, endTime: Self.noon.addingTimeInterval(9000),
            durationSeconds: 3000, rawTranscript: "First part and second part", formattedNotes: "Notes",
            micAudioPath: nil, systemAudioPath: nil, pausedSession: session
        )
    }

    // MARK: LINES
    // Fails when a line keeps the start plus the recorded seconds: 12:10:05 instead of 12:30:05.
    @Test("a line after one or two pauses reads the clock on the wall and still opens its place in the recording")
    func linesReadTheClock() {
        let you = [Self.line(5, "start"), Self.line(605, "after one"), Self.line(1205, "after two")]
        for (pauses, clocks) in [([], [5, 605, 1205]), (Self.one, [5, 1805, 2405]), (Self.two, [5, 1805, 2705])]
            as [([MeetingPause], [TimeInterval])] {
            let transcript = TranscriptFormatter.merge(
                micSegments: you, systemSegments: [], diarizationSegments: nil, meetingStart: Self.noon, pauses: pauses
            )
            #expect(transcript == zip(clocks, you).map { "[\(Self.clock($0))] You: \($1.text)" }.joined(separator: "\n"))

            let session = MeetingPausedSession(start: Self.noon, end: Self.noon.addingTimeInterval(9000), pauses: pauses)
            let stored = MeetingPauses(sessions: [session])
            #expect(Self.offsets(of: transcript, pauses: stored) == [5, 605, 1205])
            let lines = SpeakerBackfillService.labelLines(transcript: transcript, timelineStart: Self.noon, pauses: stored)
            #expect(lines.map(\.start) == [5, 605, 1205])
        }
    }

    // Fails when the words after a pause join the line before it, because a pause leaves no gap in recorded time.
    @Test("a sentence right after a pause starts a line of its own at the end of the pause")
    func pauseBreaksALine() {
        let words = [Self.line(598, "before"), Self.line(600, "after")]
        func merged(_ pauses: [MeetingPause]) -> String {
            TranscriptFormatter.merge(micSegments: words, systemSegments: [], diarizationSegments: nil,
                                      meetingStart: Self.noon, pauses: pauses)
        }
        #expect(merged(Self.one) == "[\(Self.clock(598))] You: before\n[\(Self.clock(1800))] You: after")
        #expect(merged([]) == "[\(Self.clock(598))] You: before after")
    }

    @Test("a moment inside a pause is the moment the pause began")
    func insideAPause() {
        #expect(Self.two.pausedSeconds(beforeClock: 600) == 0)
        #expect(Self.two.pausedSeconds(beforeClock: 1000) == 400)
        #expect(Self.two.pausedSeconds(beforeClock: 1800) == 1200)
        #expect(Self.two.pausedSeconds(beforeClock: 2405) == 1205)
        #expect(Self.two.pausedSeconds(beforeClock: 2700) == 1500)
    }

    // Fails when the live name is looked up under the recorded time: the row carries the clock time.
    @MainActor
    @Test("a provisional name finds its live line after a pause")
    func liveNames() {
        let names = LiveProvisionalSpeakerNames()
        names.record(segments: [Self.line(605, "hello")], meetingStart: Self.noon, pauses: Self.one, customWords: [], name: "Fixture")
        #expect(names.namesByLine == [LiveProvisionalSpeakerNames.key(timestamp: Self.clock(1805), text: "hello"): "Fixture"])
    }

    @Test("a second pass that counts from 00:00:00 and a meeting without pauses are left alone")
    func otherTimesStay() {
        let stored = MeetingPauses(sessions: [.init(start: Self.noon, end: Self.noon.addingTimeInterval(3600), pauses: Self.one)])
        let midnight = Calendar(identifier: .gregorian).startOfDay(for: Self.noon)
        #expect(stored.recordedSeconds(forClock: 1900, from: midnight) == 1900)
        #expect(MeetingPauses().recordedSeconds(forClock: 1900, from: Self.noon) == 1900)
        #expect(MeetingPauses(sessions: [.init(start: Self.noon, pauses: [])]).json == nil)
        #expect(MeetingPauses.decode(nil).isEmpty && MeetingPauses.decode("broken").isEmpty)
    }

    // MARK: RESUMED
    private static let later = noon.addingTimeInterval(7200)
    private static let first = MeetingPausedSession(start: noon, end: noon.addingTimeInterval(3600), pauses: one)
    private static let second = MeetingPausedSession(start: later, end: later.addingTimeInterval(900),
                                                     pauses: [.init(at: 60, seconds: 30)])

    // Fails when the pauses of the first session count for the lines of the second one, or the other way round.
    @Test("each session of a resumed meeting counts its own pauses only")
    func resumedMeeting() throws {
        let store = try makeStore()
        let id = try insert(store, pauses: MeetingPauses(sessions: [Self.first]))
        #expect(try store.meeting(id: id)?.durationSeconds == 2400)
        _ = try store.prepareMeetingForResume(id: id)
        // The live write and the one at Stop name the same session once.
        try store.addMeetingPauses(id: id, session: .init(start: Self.later, pauses: Self.second.pauses))
        try complete(id, in: store, session: Self.second)

        let pauses = try #require(try store.meeting(id: id)).pauses
        #expect(pauses == MeetingPauses(sessions: [Self.first, Self.second]))
        #expect(pauses.recordedSeconds(forClock: 1805, from: Self.noon) == 605)
        #expect(pauses.recordedSeconds(forClock: 7230, from: Self.noon) == 7230)
        #expect(pauses.recordedSeconds(forClock: 7300, from: Self.noon) == 7270)

        // A resumed session without a pause adds nothing, and its lines belong to no other session.
        _ = try store.prepareMeetingForResume(id: id)
        try complete(id, in: store, session: nil)
        #expect(try store.meeting(id: id)?.pauses == pauses)
        #expect(pauses.recordedSeconds(forClock: 20_000, from: Self.noon) == 20_000)
    }

    @Test("a discarded or failed resume gets its pauses back, and a crash keeps those of both sessions")
    func resumeThatEndsEarly() throws {
        let store = try makeStore()
        let stored = MeetingPauses(sessions: [Self.first])
        let id = try insert(store, pauses: stored)
        _ = try store.prepareMeetingForResume(id: id)
        try store.addMeetingPauses(id: id, session: Self.second)
        #expect(try store.restoreResumedMeetingIfNeeded(id: id))
        #expect(try store.meeting(id: id)?.pauses == stored)

        _ = try store.prepareMeetingForResume(id: id)
        try store.addMeetingPauses(id: id, session: Self.second)
        try store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
            .init(timestampLabel: "14:01:40", speaker: "You", startSeconds: 70, endSeconds: 72, text: "Resumed words"),
        ])
        #expect(try store.recoverLiveMeetingFromTranscriptCheckpoints(id: id))
        #expect(try store.meeting(id: id)?.pauses == MeetingPauses(sessions: [Self.first, Self.second]))
    }

    // Fails when a session a crash left open takes in the lines of the session after it.
    @Test("a session without an end is closed when its meeting is resumed")
    func openSessionIsClosed() throws {
        let store = try makeStore()
        let id = try insert(store, pauses: MeetingPauses(sessions: [.init(start: Self.noon, pauses: Self.one)]))
        let before = Date()
        _ = try store.prepareMeetingForResume(id: id)
        let end = try #require(try store.meeting(id: id)?.pauses.sessions.first?.end)
        #expect(end.timeIntervalSince(before) > -1 && end.timeIntervalSinceNow < 1)
    }

    // MARK: STORED WITH THE MEETING
    @Test("the text of a second pass takes no pause along, and a guarded write that fails changes none")
    func secondPass() throws {
        let store = try makeStore()
        let stored = MeetingPauses(sessions: [Self.first])
        let id = try insert(store, pauses: stored)
        func replace(_ expected: String?, pauses: MeetingPauses?) throws {
            try store.updateMeetingTranscriptAndSummary(
                id: id, rawTranscript: "[00:10:05] You: pass", formattedNotes: "Notes", selectedTemplateID: "auto",
                selectedTemplateName: "Auto", selectedTemplateKind: .auto, selectedTemplatePrompt: "",
                pauses: pauses, replacing: expected.map { (transcript: $0, formattedNotes: "Notes") }
            )
        }
        #expect(throws: DictationStoreError.self) { try replace("Other text", pauses: MeetingPauses()) }
        #expect(try store.meeting(id: id)?.pauses == stored)
        try replace("First part", pauses: nil)
        #expect(try store.meeting(id: id)?.pauses == stored)
        #expect(try store.meeting(id: id)?.rawTranscript == "[00:10:05] You: pass")
        try replace("[00:10:05] You: pass", pauses: MeetingPauses())
        #expect(try store.meeting(id: id)?.pauses.isEmpty == true)
        try store.addMeetingPauses(id: id, session: Self.first)
        try replace(nil, pauses: MeetingPauses())
        #expect(try store.meeting(id: id)?.pauses.isEmpty == true)
    }

    @Test("a library from before the pauses opens, reads as before and takes them from then on")
    func olderLibrary() throws {
        let store = try makeStore()
        let id = try insert(store, transcript: "[12:10:05] You: old", pauses: MeetingPauses())
        var db: OpaquePointer?
        #expect(sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        for table in ["meetings", "meeting_resume_snapshots"] {
            #expect(sqlite3_exec(db, "ALTER TABLE \(table) DROP COLUMN meeting_pauses", nil, nil, nil) == SQLITE_OK)
        }
        sqlite3_close(db)

        try store.migrateIfNeeded()
        try store.migrateIfNeeded()
        let meeting = try #require(try store.meeting(id: id))
        #expect(meeting.pauses.isEmpty && meeting.durationSeconds == 3600)
        #expect(meeting.pauses.recordedSeconds(forClock: 605, from: Self.noon) == 605)
        _ = try store.prepareMeetingForResume(id: id)
        try complete(id, in: store, session: Self.second)
        #expect(try store.meeting(id: id)?.pauses == MeetingPauses(sessions: [Self.second]))
        try store.deleteMeeting(id: id)
        #expect(try store.textRecordsNeedingSync().allSatisfy { $0.meetingPauses == nil })
    }

    @Test("the pauses travel with a synced meeting, and a device that does not know them loses none")
    func synced() throws {
        let store = try makeStore()
        let stored = MeetingPauses(sessions: [Self.first])
        _ = try insert(store, pauses: stored)
        let record = try #require(try store.textRecordsNeedingSync().first { $0.kind == .meeting })
        #expect(record.endedAt == Self.noon.addingTimeInterval(3600))
        let cloud = TranscriberICloudSyncEngine.syncZoneCloudRecord(from: record)
        var received = try #require(TranscriberICloudSyncEngine.syncTextRecord(from: cloud))
        #expect(MeetingPauses.decode(received.meetingPauses) == stored)

        let other = try makeStore()
        try other.upsertSyncedTextRecord(received)
        #expect(try other.recentMeetings(limit: 1).first?.pauses == stored)
        received.meetingPauses = nil
        received.title = "Renamed"
        received.updatedAt += 10
        try other.upsertSyncedTextRecord(received)
        #expect(try other.recentMeetings(limit: 1).first?.pauses == stored)
        // New text without pauses has none.
        received.text = "[00:00:05] You: pass"
        received.updatedAt += 10
        try other.upsertSyncedTextRecord(received)
        #expect(try other.recentMeetings(limit: 1).first?.pauses.isEmpty == true)
    }

    // MARK: SPLIT
    private struct Slicer: MeetingAudioSlicing {
        func slice(sourceURL: URL, destinationURL: URL, start: TimeInterval, end: TimeInterval) throws {
            try Data("audio".utf8).write(to: destinationURL)
        }
    }

    // Fails when a line is sorted by its clock time, which puts all text after the pause in the last part,
    // and when a part starts at its recorded second: its lines then open the wrong place.
    @Test("a split sorts by the recording, and every part begins at its clock time with its own pauses")
    func splitMeeting() throws {
        let store = try makeStore()
        let recording = FileManager.default.temporaryDirectory.appendingPathComponent("pauses-\(UUID().uuidString).wav")
        try Data("audio".utf8).write(to: recording)
        defer { try? FileManager.default.removeItem(at: recording) }
        // Forty minutes of audio, with pauses at 10 and 20 minutes.
        let session = MeetingPausedSession(start: Self.noon, end: Self.noon.addingTimeInterval(2400 + 1500), pauses: Self.two)
        let starts: [TimeInterval] = [5, 605, 1005, 1205]
        let transcript = TranscriptFormatter.merge(
            micSegments: starts.map { Self.line($0, "at \(Int($0))") }, systemSegments: [], diarizationSegments: nil,
            meetingStart: Self.noon, pauses: Self.two
        )
        let id = try store.insertMeeting(
            title: "Fixture", calendarEventID: nil, startTime: Self.noon, endTime: Self.noon.addingTimeInterval(3900),
            rawTranscript: transcript, formattedNotes: "Notes", micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: recording.path, pauses: MeetingPauses(sessions: [session])
        )
        let service = MeetingSplitService(store: store, slicer: Slicer())
        let result = try service.run(meetingID: id, request: .init(cuts: [900], apply: true))
        #expect(result.plan.segments.map(\.lineCount) == [2, 2])

        let head = try #require(try store.meeting(id: id))
        let tailID = try #require(result.segmentMeetingIDs.last)
        let tail = try #require(try store.meeting(id: tailID))
        #expect(head.pauses.sessions.map(\.pauses) == [[.init(at: 600, seconds: 1200)]])
        #expect(tail.pauses.sessions.map(\.pauses) == [[.init(at: 300, seconds: 300)]])
        #expect(ISO8601DateFormatter().date(from: tail.startTime) == Self.noon.addingTimeInterval(2100))
        #expect(head.durationSeconds == 900 && tail.durationSeconds == 1500)
        #expect(Self.offsets(of: head.rawTranscript, pauses: head.pauses) == [5, 605])
        // The second part counts from its own start: 1005 and 1205 less the 900 before the cut.
        let start = try #require(ISO8601DateFormatter().date(from: tail.startTime))
        #expect(TranscriptTurns.turns(from: tail.rawTranscript).map {
            TranscriptPlayback.offset(lineTime: $0.timestamp ?? "", meetingStart: start, pauses: tail.pauses,
                                      recordingDuration: 1500, calendar: .current)
        } == [105, 305])

        #expect(try service.undo(meetingID: id))
        #expect(try store.meeting(id: id)?.pauses == MeetingPauses(sessions: [session]))
        #expect(try store.meeting(id: id)?.rawTranscript == transcript)
    }

    @Test("a cut right at a pause starts the next part after it, and a pause at the start stays with the first")
    func cutAtAPause() {
        let session = MeetingPausedSession(start: Self.noon, end: Self.noon.addingTimeInterval(3900),
                                           pauses: [.init(at: 0, seconds: 60)] + Self.one)
        let pauses = MeetingPauses(sessions: [session, Self.second])
        let head = pauses.part(from: 0, to: 600, meetingStart: Self.noon)
        #expect(head.sessions == [
            .init(start: Self.noon, end: Self.noon.addingTimeInterval(660), pauses: [.init(at: 0, seconds: 60)]), Self.second,
        ])
        #expect(pauses.part(from: 600, to: 2400, meetingStart: Self.noon).sessions == [Self.second])
        #expect(pauses.clockDate(recorded: 600, from: Self.noon) == Self.noon.addingTimeInterval(1860))
    }
}
