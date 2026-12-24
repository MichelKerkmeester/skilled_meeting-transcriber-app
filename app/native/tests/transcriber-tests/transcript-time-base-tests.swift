// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Time Base Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore

@Suite("Transcript time base")
struct TranscriptTimeBaseTests {
    @Test("each resume line starts a session, and speech that says the word does not")
    func sessions() {
        let first = "[10:00:05] You: a — Resumed — b"
        let later = "[15:00:00] You: later"
        #expect(TranscriptTimeBase.sessions(of: "\(first)\n\n— Resumed —\n\n\(later)\n\n— Resumed —\n\nlast") == [first, later, "last"])
        #expect(TranscriptTimeBase.sessions(of: first + "\n") == [first + "\n"])
    }

    private static let zone = TimeZone(secondsFromGMT: 0)!
    /// 4 March 2026, 14:00:00 in the fixed zone.
    private static let afternoon = Date(timeIntervalSince1970: 1_772_632_800)

    private func fromZero(_ stamps: [Int], start: Date = Self.afternoon, pauses: MeetingPauses = MeetingPauses(), length: TimeInterval = 3_600) -> Bool {
        TranscriptTimeBase.countsFromZero(stamps: stamps, start: start, pauses: pauses, recordedLength: length, timeZone: Self.zone)
    }

    @Test("the recording tells text of a pass from text on the clock, also around midnight")
    func readsTheBase() {
        #expect(TranscriptTimeBase.secondOfDay(Self.afternoon, in: Self.zone) == 14 * 3_600)
        #expect(fromZero([5, 600, 3_500]))
        #expect(!fromZero([50_405, 51_000, 53_900]))
        // Over midnight: 23:30 to 00:30.
        let late = Self.afternoon.addingTimeInterval(9.5 * 3_600)
        #expect(!fromZero([84_605, 86_390, 5, 1_700], start: late))
        #expect(fromZero([5, 600, 3_500], start: late))
        // From 00:10 both readings place some lines, and the right one places all.
        let early = Self.afternoon.addingTimeInterval(10 * 3_600 + 600)
        #expect(!fromZero([605, 1_200, 4_100], start: early))
        #expect(fromZero([5, 300, 1_200, 3_500], start: early))
        // A pause moves the clock past the recorded length.
        let paused = MeetingPauses(sessions: [.init(start: Self.afternoon, pauses: [.init(at: 600, seconds: 7_200)])])
        #expect(!fromZero([50_405, 60_000], pauses: paused))
        #expect(!fromZero([5, 600], length: 0), "without a length nothing is known")
        #expect(!fromZero([]))
    }

    private func fits(_ stamps: [Int], start: Date = Self.afternoon, pauses: MeetingPauses = MeetingPauses(), length: TimeInterval) -> Bool {
        TranscriptTimeBase.fitsRecording(stamps: stamps, start: start, pauses: pauses, recordedLength: length, timeZone: Self.zone)
    }

    @Test("the stamps decide at every hour", arguments: [600, 32_400, 52_200, 84_600])
    func stampsDecide(start: Int) {
        let begin = Self.afternoon.addingTimeInterval(TimeInterval(start - 14 * 3_600))
        let recorded = Array(stride(from: 5, to: 3_600, by: 60))
        let clock = recorded.map { ($0 + start) % 86_400 }
        #expect(!fromZero(clock, start: begin) && fits(clock, start: begin, length: 3_600))
        #expect(fromZero(recorded, start: begin) && fits(recorded, start: begin, length: 3_600))
        #expect(clock.map { Int(TranscriptTimeBase.clockSeconds(of: $0, since: start)) } == recorded)
    }

    @Test("times that fit neither clock have no place in the recording, and a tie is read on the clock")
    func noFitAndTie() {
        #expect(!fits([36_005], length: 600))
        #expect(!fits([], length: 600) && !fits([], length: 0))
        #expect(fits([36_005], length: 0), "without a length nothing speaks against it")
        #expect(!fromZero([700], start: Self.afternoon.addingTimeInterval(60 - 14 * 3_600)))
    }

    /// A start read in another time zone lies one hour off. Half of the lines still fell inside the
    /// two hours, and the old code took that as a match.
    @Test("a start that is one hour off fits no clock", arguments: [-3_600, 0, 3_600])
    func shiftedStart(shift: Int) {
        let stamps = Array(stride(from: 14 * 3_600, to: 16 * 3_600, by: 60))
        #expect(fits(stamps, start: Self.afternoon.addingTimeInterval(TimeInterval(shift)), length: 7_200) == (shift == 0))
    }

    @Test("one stamp in ten may lie outside the recording, two may not, and a pause moves no line out")
    func fewStrayStamps() {
        let nine = Array(stride(from: 50_400, to: 50_940, by: 60))
        #expect(fits(nine + [70_000], length: 600))
        #expect(!fits(nine.dropLast() + [70_000, 70_001], length: 600))
        let paused = MeetingPauses(sessions: [.init(start: Self.afternoon, pauses: [.init(at: 300, seconds: 7_200)])])
        #expect(fits([50_405, 57_900, 58_190], pauses: paused, length: 600))
    }

    @Test("a pass gets clock times with the pauses of its session, and other lines stay")
    func writesTheClock() {
        let pass = "[00:00:05] You: one\nwords without a time\n[00:10:00] Speaker 1: two [00:00:01]"
        #expect(TranscriptTimeBase.onClock(pass, from: Self.afternoon, pauses: [.init(at: 300, seconds: 60)], timeZone: Self.zone)
            == "[14:00:05] You: one\nwords without a time\n[14:11:00] Speaker 1: two [00:00:01]")
        let late = Self.afternoon.addingTimeInterval(10 * 3_600 - 60)
        #expect(TranscriptTimeBase.onClock("[00:02:00] You: next day", from: late, pauses: [], timeZone: Self.zone) == "[00:01:00] You: next day")
        #expect(TranscriptTimeBase.counting("[00:05:00] You: cut\n[00:09:00] You: later", from: 300) == "[00:00:00] You: cut\n[00:04:00] You: later")
    }

    @Test("only a time of three plain fields is a stamp")
    func stamps() {
        #expect(TranscriptTimeBase.seconds(ofLine: "[01:02:03] You: a") == 3_723)
        for text in ["[24:00:00] a", "[08:24] a", "[-1:00:00] a", "01:02:03 a", "[] a"] {
            #expect(TranscriptTimeBase.seconds(ofLine: text) == nil, "\(text)")
        }
        #expect(TranscriptTimeBase.isResumeMark("— Resumed —") && !TranscriptTimeBase.isResumeMark("You: Resumed"))
    }

    @Test("each line knows its session, and the texts of the sessions agree")
    func linesKnowTheirSession() {
        let transcript = "a\nb\n\n— Resumed —\n\nc\n— Resumed —\nd"
        let lines = transcript.components(separatedBy: "\n")
        #expect(TranscriptTimeBase.sessionIndices(ofLines: lines) == [0, 0, 0, 1, 1, 1, 2, 2])
        #expect(TranscriptTimeBase.sessions(of: transcript) == ["a\nb", "c", "d"])
        #expect(TranscriptTimeBase.sessionIndices(ofLines: ["— Resumed —", "a"]) == [0, 0])
    }
}
