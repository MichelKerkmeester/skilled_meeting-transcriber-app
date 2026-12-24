// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Time Base
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. TIME BASE
/// Tells which lines of a saved transcript belong to one recording, and from where their times count.
/// A recording writes the time on the clock. An import counts from 00:00:00, and so did every pass
/// over a recording before the pass wrote clock times.
public enum TranscriptTimeBase {
    /// A stored start has whole seconds and a line can end just after the last sound.
    private static let slack: TimeInterval = 2

    /// The line between the transcripts of a resumed meeting, as the store and the app write it.
    private static let resumeLine = "— Resumed —"
    private static let resumeMark = "\n\(resumeLine)\n"
    private static let day = 86_400

    /// The text of each recording session, in order. A meeting that was never resumed has one.
    /// Each session has its own clock and its own audio, and the row names one recording at most, so
    /// the lines of a transcript with more than one session cannot all be placed in that recording.
    public static func sessions(of transcript: String) -> [String] {
        let parts = transcript.components(separatedBy: resumeMark)
        return parts.count == 1 ? parts : parts.map { $0.trimmingCharacters(in: .newlines) }
    }

    public static func isResumeMark(_ line: String) -> Bool {
        line == resumeLine
    }

    /// The session each line of a transcript belongs to, counted from zero, for a reader that keeps the
    /// lines in place. The line between two sessions counts to the later one.
    public static func sessionIndices(ofLines lines: [String]) -> [Int] {
        var session = 0
        return lines.indices.map { index in
            if isResumeMark(lines[index]), index > 0, index < lines.count - 1 { session += 1 }
            return session
        }
    }

    // MARK: - 3. STAMPS
    /// The seconds of an `HH:mm:ss` time, or nil when the text is not one. Only bare digits are a
    /// clock field, which keeps a sign or a stray unit out.
    public static func seconds(ofStamp text: some StringProtocol) -> Int? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        var values: [Int] = []
        for part in parts {
            guard (1...2).contains(part.count), part.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let value = Int(part) else { return nil }
            values.append(value)
        }
        guard values[0] < 24, values[1] < 60, values[2] < 60 else { return nil }
        return values[0] * 3_600 + values[1] * 60 + values[2]
    }

    /// The seconds of the `[HH:mm:ss]` time a line begins with.
    public static func seconds(ofLine line: String) -> Int? {
        guard line.first == "[", let close = line.firstIndex(of: "]") else { return nil }
        return seconds(ofStamp: line[line.index(after: line.startIndex)..<close])
    }

    public static func secondOfDay(_ date: Date, in timeZone: TimeZone = .current) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        return (parts.hour ?? 0) * 3_600 + (parts.minute ?? 0) * 60 + (parts.second ?? 0)
    }

    /// Seconds on the clock from the start of a recording to a time. A time more than half a day before
    /// the start belongs to the next day, which a meeting across midnight produces.
    public static func clockSeconds(of stamp: Int, since startSecond: Int) -> TimeInterval {
        let seconds = stamp - startSecond
        return TimeInterval(seconds < -day / 2 ? seconds + day : seconds)
    }

    // MARK: - 4. READING
    /// Whether the times of one session count from the start of its recording instead of being times
    /// on the clock. The recording decides: the reading that places more lines inside it is right, and
    /// the clock wins when both place as many. The whole session is read at once, because shortly
    /// after midnight a single line can fit both. Without a length the text is read on the clock.
    public static func countsFromZero(
        stamps: [Int], start: Date, pauses: MeetingPauses, recordedLength: TimeInterval, timeZone: TimeZone = .current
    ) -> Bool {
        guard recordedLength > 0 else { return false }
        let inside = linesInside(stamps: stamps, start: start, pauses: pauses, recordedLength: recordedLength, timeZone: timeZone)
        return inside.fromZero > inside.onClock
    }

    /// Whether at least nine in ten times fall inside the recording on the better of the two clocks. A
    /// start read in another time zone still places part of a long recording, and would move every line
    /// by hours. Without a length only a text without times does not fit.
    public static func fitsRecording(
        stamps: [Int], start: Date, pauses: MeetingPauses, recordedLength: TimeInterval, timeZone: TimeZone = .current
    ) -> Bool {
        guard !stamps.isEmpty, recordedLength > 0 else { return !stamps.isEmpty }
        let inside = linesInside(stamps: stamps, start: start, pauses: pauses, recordedLength: recordedLength, timeZone: timeZone)
        return max(inside.onClock, inside.fromZero) * 10 >= stamps.count * 9
    }

    private static func linesInside(
        stamps: [Int], start: Date, pauses: MeetingPauses, recordedLength: TimeInterval, timeZone: TimeZone
    ) -> (onClock: Int, fromZero: Int) {
        let startSecond = secondOfDay(start, in: timeZone)
        let limit = recordedLength + slack
        var onClock = 0
        var fromZero = 0
        for stamp in stamps {
            if TimeInterval(stamp) <= limit { fromZero += 1 }
            let clock = clockSeconds(of: stamp, since: startSecond)
            if clock >= -slack, pauses.recordedSeconds(forClock: clock, from: start) <= limit { onClock += 1 }
        }
        return (onClock, fromZero)
    }

    /// The same answer for a stored meeting that was never resumed. `recordedLength` is the length of
    /// its audio when the caller measured it.
    public static func countsFromZero(
        _ meeting: MeetingRecord, start: Date, recordedLength: TimeInterval? = nil, timeZone: TimeZone = .current
    ) -> Bool {
        if meeting.source == .audioImport { return true }
        return countsFromZero(stamps: stamps(of: meeting), start: start, pauses: meeting.pauses,
                              recordedLength: recordedLength ?? meeting.durationSeconds, timeZone: timeZone)
    }

    /// Whether the lines of a stored meeting that was never resumed can be placed in its recording.
    public static func fitsRecording(
        _ meeting: MeetingRecord, start: Date, recordedLength: TimeInterval? = nil, timeZone: TimeZone = .current
    ) -> Bool {
        fitsRecording(stamps: stamps(of: meeting), start: start, pauses: meeting.pauses,
                      recordedLength: recordedLength ?? meeting.durationSeconds, timeZone: timeZone)
    }

    private static func stamps(of meeting: MeetingRecord) -> [Int] {
        meeting.rawTranscript.components(separatedBy: "\n")
            .compactMap { seconds(ofLine: $0.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }

    // MARK: - 5. WRITING
    /// The text of a pass, whose times count from 00:00:00, with every line at its time on the clock.
    public static func onClock(
        _ transcript: String, from start: Date, pauses: [MeetingPause], timeZone: TimeZone = .current
    ) -> String {
        restamping(transcript) { secondOfDay(pauses.clockDate(recorded: TimeInterval($0), from: start), in: timeZone) }
    }

    /// The lines of a recording that counts from 00:00:00, counted from a later place in it.
    public static func counting(_ transcript: String, from offset: TimeInterval) -> String {
        restamping(transcript) { max(0, Int((TimeInterval($0) - offset).rounded(.down))) }
    }

    private static func restamping(_ transcript: String, _ change: (Int) -> Int) -> String {
        transcript.components(separatedBy: "\n").map { line in
            guard let old = seconds(ofLine: line), let close = line.firstIndex(of: "]") else { return line }
            let new = change(old)
            return "[" + String(format: "%02d:%02d:%02d", new / 3_600, new % 3_600 / 60, new % 60) + String(line[close...])
        }.joined(separator: "\n")
    }
}
