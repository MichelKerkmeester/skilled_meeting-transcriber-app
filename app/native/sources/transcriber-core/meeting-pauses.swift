// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Pauses
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A recording stands still in a pause and the clock on the wall does not. The text of a meeting
// carries clock times, its audio carries recorded times, and this file is the only step between them.
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. PAUSE
/// One pause: how much of its session was recorded before it, and how long it took.
public struct MeetingPause: Codable, Equatable, Sendable {
    public let at: TimeInterval
    public let seconds: TimeInterval

    public init(at: TimeInterval, seconds: TimeInterval) {
        self.at = max(0, at)
        self.seconds = max(0, seconds)
    }
}

extension Array where Element == MeetingPause {
    /// How long the meeting had been paused before a recorded moment. A moment right at a pause
    /// lies after it, because the audio after a pause begins there.
    public func pausedSeconds(beforeRecorded recorded: TimeInterval) -> TimeInterval {
        reduce(0) { $1.at <= recorded ? $0 + $1.seconds : $0 }
    }

    /// The clock time of a recorded moment. Every line of a transcript gets its time here.
    public func clockDate(recorded: TimeInterval, from start: Date) -> Date {
        start.addingTimeInterval(recorded + pausedSeconds(beforeRecorded: recorded))
    }

    /// The way back: how long the meeting had been paused at a moment on the clock. A moment inside
    /// a pause is the moment the pause began.
    public func pausedSeconds(beforeClock clock: TimeInterval) -> TimeInterval {
        var paused: TimeInterval = 0
        for pause in sorted(by: { $0.at < $1.at }) {
            let into = clock - (pause.at + paused)
            guard into > 0 else { break }
            guard into >= pause.seconds else { return paused + into }
            paused += pause.seconds
        }
        return paused
    }
}

// MARK: - 3. SESSION
/// The pauses of one recording session. A resumed meeting has more than one session, and each one
/// counts its audio from its own start.
public struct MeetingPausedSession: Codable, Equatable, Sendable {
    public let start: Date
    /// Nil while it records, and after a crash until the meeting is resumed.
    public var end: Date?
    public var pauses: [MeetingPause]

    public init(start: Date, end: Date? = nil, pauses: [MeetingPause]) {
        self.start = start
        self.end = end
        self.pauses = pauses
    }

    /// A stored date can lose its fraction, and a line carries whole seconds.
    func holds(_ date: Date) -> Bool {
        date.timeIntervalSince(start) > -1 && end.map { date.timeIntervalSince($0) < 1 } ?? true
    }

    func isSameSession(startingAt date: Date) -> Bool { abs(start.timeIntervalSince(date)) < 0.5 }
}

// MARK: - 4. MEETING
/// Every pause of a meeting, as stored with it. Sessions without a pause are not listed, so a line
/// outside the listed ones reads exactly as it did before pauses were stored.
public struct MeetingPauses: Codable, Equatable, Sendable {
    public private(set) var sessions: [MeetingPausedSession]

    public init(sessions: [MeetingPausedSession] = []) {
        self.sessions = sessions.filter { !$0.pauses.isEmpty }.sorted { $0.start < $1.start }
    }

    public var isEmpty: Bool { sessions.isEmpty }
    public var totalSeconds: TimeInterval { sessions.flatMap(\.pauses).reduce(0) { $0 + $1.seconds } }

    /// Adds a session, or replaces what was stored of it while it recorded.
    public func adding(_ session: MeetingPausedSession) -> MeetingPauses {
        MeetingPauses(sessions: removing(sessionStartingAt: session.start).sessions + [session])
    }

    public func removing(sessionStartingAt start: Date) -> MeetingPauses {
        MeetingPauses(sessions: sessions.filter { !$0.isSameSession(startingAt: start) })
    }

    /// Ends a session a crash left open, so the lines of the next one never count into it.
    public func closed(at date: Date) -> MeetingPauses {
        MeetingPauses(sessions: sessions.map {
            MeetingPausedSession(start: $0.start, end: $0.end ?? date, pauses: $0.pauses)
        })
    }

    private func pauses(at date: Date) -> MeetingPausedSession? { sessions.last { $0.holds(date) } }

    /// The stored session that began at this time, or nil when it had no pause.
    public func session(startingAt start: Date) -> MeetingPausedSession? {
        sessions.last { abs($0.start.timeIntervalSince(start)) < 1 }
    }

    /// Seconds into the recording for a line that stands `clock` seconds after the meeting began.
    public func recordedSeconds(forClock clock: TimeInterval, from meetingStart: Date) -> TimeInterval {
        let date = meetingStart.addingTimeInterval(clock)
        guard let session = pauses(at: date) else { return clock }
        return clock - session.pauses.pausedSeconds(beforeClock: date.timeIntervalSince(session.start))
    }

    /// The clock time of a moment in the first session.
    public func clockDate(recorded: TimeInterval, from meetingStart: Date) -> Date {
        (pauses(at: meetingStart)?.pauses ?? []).clockDate(recorded: recorded, from: meetingStart)
    }

    /// The clock time at which the first session had recorded this much, before a pause that begins there.
    public func clockEnd(recorded: TimeInterval, from meetingStart: Date) -> Date {
        let earlier = (pauses(at: meetingStart)?.pauses ?? []).filter { $0.at < recorded }
        return earlier.clockDate(recorded: recorded, from: meetingStart)
    }

    /// The pauses of one part of a split meeting, whose audio counts from the start of that part.
    /// Later sessions go along whole, because the split leaves their lines in one of the parts.
    public func part(from start: TimeInterval, to end: TimeInterval, meetingStart: Date) -> MeetingPauses {
        guard let first = pauses(at: meetingStart) else { return self }
        let opens = start <= 0
        let part = MeetingPausedSession(
            start: opens ? meetingStart : clockDate(recorded: start, from: meetingStart),
            end: clockEnd(recorded: end, from: meetingStart),
            // A pause right at the cut lies before this part. The first part has nothing before it.
            pauses: first.pauses.filter { ($0.at > start || opens) && $0.at < end }
                .map { MeetingPause(at: $0.at - start, seconds: $0.seconds) }
        )
        return MeetingPauses(sessions: [part] + sessions.filter { $0.start != first.start })
    }

    // MARK: - 5. STORED FORM
    /// The stored form, or nil for a meeting without pauses.
    public var json: String? {
        guard !isEmpty else { return nil }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(sessions)).map { String(decoding: $0, as: UTF8.self) }
    }

    public static func decode(_ json: String?) -> MeetingPauses {
        guard let json else { return MeetingPauses() }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return MeetingPauses(sessions: (try? decoder.decode([MeetingPausedSession].self, from: Data(json.utf8))) ?? [])
    }
}
