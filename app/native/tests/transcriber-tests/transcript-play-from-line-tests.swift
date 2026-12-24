// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Play From Line Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Transcript play from line")
struct TranscriptPlayFromLineTests {
    /// A fixed zone keeps a clock time in a test meaning one instant, which the
    /// arithmetic between two clock times depends on.
    private static let zone = TimeZone(secondsFromGMT: 0) ?? .current

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }()

    /// A start time on one fixed day, so the arithmetic is about the clock only.
    private static func startDate(_ clock: String) -> Date {
        let parts = clockParts(clock)
        var components = DateComponents()
        components.year = 2026
        components.month = 3
        components.day = 4
        components.hour = parts.hour
        components.minute = parts.minute
        components.second = parts.second
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }

    private static func clockParts(_ clock: String) -> (hour: Int, minute: Int, second: Int) {
        let parts = clock.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 3 else { return (0, 0, 0) }
        return (parts[0], parts[1], parts[2])
    }

    private static func offset(_ lineTime: String, start startTime: String, duration: TimeInterval) -> TimeInterval? {
        TranscriptPlayback.offset(
            lineTime: lineTime,
            meetingStart: startDate(startTime),
            recordingDuration: duration,
            calendar: calendar
        )
    }

    @Test("a line inside the recording maps to its offset")
    func offsetInsideRecording() {
        #expect(Self.offset("14:03:20", start: "14:00:00", duration: 3600) == 200)
        #expect(Self.offset("14:00:00", start: "14:00:00", duration: 3600) == 0)
    }

    @Test("a line at the end of the recording is still placeable")
    func offsetAtRecordingEnd() {
        #expect(Self.offset("15:00:00", start: "14:00:00", duration: 3600) == 3600)
    }

    @Test("a line before the meeting start cannot be placed")
    func offsetBeforeStart() {
        // Reading a clock that runs backwards as the same day would put this line
        // almost a day into a one hour recording, so it has no place at all.
        #expect(Self.offset("13:59:00", start: "14:00:00", duration: 3600) == nil)
    }

    @Test("a meeting that crosses midnight keeps its early lines placeable")
    func offsetAcrossMidnight() {
        #expect(Self.offset("00:01:00", start: "23:59:00", duration: 600) == 120)
        #expect(Self.offset("00:12:00", start: "23:59:00", duration: 600) == nil)
    }

    @Test("a line past the end of the recording has no offset")
    func offsetPastRecordingEnd() {
        #expect(Self.offset("15:30:00", start: "14:00:00", duration: 3600) == nil)
    }

    @Test("a time that is not a clock time has no offset")
    func offsetRejectsOtherTimes() {
        #expect(Self.offset("14:03", start: "14:00:00", duration: 3600) == nil)
        #expect(Self.offset("", start: "14:00:00", duration: 3600) == nil)
        #expect(Self.offset("14:03:61", start: "14:00:00", duration: 3600) == nil)
        #expect(Self.offset("2:03:20 pm", start: "14:00:00", duration: 3600) == nil)
    }

    @Test("the line being spoken is the last one that has started")
    func activeLineFollowsTheClock() {
        let lines: [(id: Int, offset: TimeInterval)] = [(0, 0), (1, 10), (2, 30)]
        #expect(TranscriptPlayback.activeLineID(at: 15, lines: lines) == 1)
        #expect(TranscriptPlayback.activeLineID(at: 0, lines: lines) == 0)
        #expect(TranscriptPlayback.activeLineID(at: 30, lines: lines) == 2)
        #expect(TranscriptPlayback.activeLineID(at: 45, lines: lines) == 2)
    }

    @Test("no line is being spoken before the first one starts")
    func activeLineBeforeFirst() {
        let lines: [(id: Int, offset: TimeInterval)] = [(0, 12), (1, 40)]
        #expect(TranscriptPlayback.activeLineID(at: 5, lines: lines) == nil)
    }

    @Test("a transcript without lines has no active line")
    func activeLineWithoutLines() {
        #expect(TranscriptPlayback.activeLineID(at: 5, lines: []) == nil)
    }

    @Test("an imported file counts from zero, and a recorded meeting from its start")
    func offsetsOfAWholeTranscript() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let start = try #require(ISO8601DateFormatter().date(from: "2026-10-07T14:00:00Z"))
        let imported = TranscriptChatMessage.messages(from: "[00:00:05] You: Hello.\n[01:02:03] Speaker 1: Bye.")
        let recorded = TranscriptChatMessage.messages(from: "[14:00:05] You: Hello.\n[15:02:03] Speaker 1: Bye.")
        for messages in [imported, recorded] {
            let offsets = TranscriptPlayback.offsets(in: messages, meetingStart: start, recordedLength: 3_800, calendar: calendar)
            #expect(messages.compactMap { offsets[$0.id] } == [5, 3_723])
            #expect(messages.map { TranscriptPlayback.timeLabel($0.timestamp, offset: offsets[$0.id]) } == ["00:05", "1:02:03"])
        }
        // A line without a known place shows no wall clock. A time counted from zero is its place.
        #expect(TranscriptPlayback.timeLabel("14:00:05", offset: nil) == nil)
        #expect(TranscriptPlayback.timeLabel("08:24", offset: nil) == "08:24")
        #expect(MeetingTranscriptView.turnLayout(columnWidth: 532, factor: 1.5) == .compactGutter)
        #expect(MeetingTranscriptView.turnLayout(columnWidth: 760, factor: 1.5) == .gutter)
        #expect(MeetingTranscriptView.turnLayout(columnWidth: 0, factor: 1) == .gutter)
        #expect(TranscriptPlayback.offsets(in: recorded, meetingStart: nil).isEmpty)
        // The recording stood still in a pause of a minute, so a line after it plays a minute earlier.
        let pauses = MeetingPauses(sessions: [MeetingPausedSession(start: start, pauses: [MeetingPause(at: 60, seconds: 60)])])
        let paused = TranscriptPlayback.offsets(in: recorded, meetingStart: start, pauses: pauses, calendar: calendar)
        #expect(recorded.compactMap { paused[$0.id] } == [5, 3_663])
    }

    // Fails when a line of a pass subtracts the time of day: 00:05:00 of a 14:00 meeting was ten hours in.
    @Test("text that counts from zero plays where it says, each session of a resumed meeting by itself")
    @MainActor
    func offsetsFromZero() {
        func offsets(_ transcript: String, start: String = "14:00:00", imported: Bool = false) -> [TimeInterval] {
            let turns = TranscriptTurns.turns(from: transcript)
            let found = TranscriptPlayback.offsets(in: turns, meetingStart: Self.startDate(start), pauses: MeetingPauses(),
                                                   recordedLength: 3_600, isImported: imported, calendar: Self.calendar)
            return turns.compactMap { found[$0.id] }
        }
        #expect(offsets("[00:00:05] You: a\n[00:05:00] Speaker 1: b") == [5, 300])
        #expect(offsets("[14:00:05] You: a\n[14:05:00] Speaker 1: b") == [5, 300])
        #expect(offsets("[23:59:30] You: a\n[00:01:00] Speaker 1: b", start: "23:59:00") == [30, 120])
        #expect(offsets("[00:20:00] You: a", start: "00:10:00", imported: true) == [1_200])
        #expect(offsets("[14:00:05] You: a\n[14:05:00] You: b\n\n— Resumed —\n\n[00:00:07] Speaker 1: c\n[00:06:00] You: d")
            == [5, 300, 7, 360])
    }

    // Fails when a clock time from the notes is used as a place: 14:12:30 was fourteen hours into the recording.
    @Test("a time in the notes opens its place, on the clock or from zero, and the chapter follows the player")
    func sourceTimes() {
        let meeting = MeetingRecord(
            id: 1, title: "Synthetic", startTime: ISO8601DateFormatter().string(from: Self.startDate("14:00:00")), durationSeconds: 3_600,
            rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil,
            pauses: MeetingPauses(sessions: [.init(start: Self.startDate("14:00:00"), pauses: [.init(at: 600, seconds: 300)])])
        )
        func place(_ seconds: TimeInterval) -> TimeInterval {
            TranscriptPlayback.place(ofSourceTime: seconds, in: meeting, calendar: Self.calendar)
        }
        #expect(place(750) == 750)
        #expect(place(14 * 3_600 + 300) == 300)
        #expect(place(14 * 3_600 + 1_200) == 900, "the pause is not in the recording")
        #expect(place(20 * 3_600) == 20 * 3_600)
        let chapters = [ContextRailModel.Chapter(title: "One", seconds: 50_700, place: 300),
                        ContextRailModel.Chapter(title: "Two", seconds: 51_600, place: 900)]
        #expect(ContextRailModel.activeChapterID(in: chapters, at: 400) == chapters[0].id)
    }

    // Fails when the size of the number decides: 00:30:00 of a meeting from 00:20 opened minute 30.
    @Test("shortly after midnight the transcript tells whether a time in the notes is on the clock")
    func sourceTimesAfterMidnight() {
        func place(_ seconds: TimeInterval, _ transcript: String, source: MeetingSource = .meeting) -> TimeInterval {
            let meeting = MeetingRecord(
                id: 1, title: "Synthetic", startTime: ISO8601DateFormatter().string(from: Self.startDate("00:20:00")),
                durationSeconds: 3_600, rawTranscript: transcript, formattedNotes: "", wordCount: 0, folderID: nil, source: source
            )
            return TranscriptPlayback.place(ofSourceTime: seconds, in: meeting, calendar: Self.calendar)
        }
        let onClock = "[00:20:05] You: a\n[00:30:00] Speaker 1: b\n[01:10:00] You: c"
        let fromZero = "[00:00:05] You: a\n[00:30:00] Speaker 1: b\n[00:50:00] You: c"
        #expect(place(1_800, onClock) == 600)
        #expect(place(1_800, fromZero) == 1_800)
        #expect(place(1_800, onClock, source: .audioImport) == 1_800)
        #expect(place(1_800, "") == 1_800, "without lines the number itself decides")
        #expect(place(1_800, onClock + "\n\n— Resumed —\n\n[00:00:07] You: d\n[00:25:00] You: e") == 600)
        #expect(place(1_500, onClock + "\n\n— Resumed —\n\n[00:00:07] You: d\n[00:25:00] You: e") == 1_500)
    }
}
