// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Mode
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. CAPTURE MODE
/// How a meeting listens. A call mixes the call's own audio with the room mic
/// and splits the speakers; in person records the mic alone, like a voice note,
/// and leaves the room as one source unless in-room diarization is on.
public enum MeetingCaptureMode: String, Codable, CaseIterable, Sendable {
    case call = "call"
    case inPerson = "in_person"

    public var label: String {
        switch self {
        case .call: return "Live meeting"
        case .inPerson: return "In person"
        }
    }

    public var detail: String {
        switch self {
        case .call: return "Call audio plus your mic, speakers split."
        case .inPerson: return "Mic only, like a voice note."
        }
    }

    /// Only a call opens the system audio tap.
    public var usesSystemAudio: Bool { self == .call }

    /// The mode a calendar event gets when nobody chose one: an event with a
    /// meeting link is a call, an event without one happens in the room.
    public static func defaultForEvent(hasMeetingLink: Bool) -> MeetingCaptureMode {
        hasMeetingLink ? .call : .inPerson
    }

    /// A manual recording has no event to read a mode from, so it keeps the
    /// pre-setting behaviour of capturing the call.
    public static let manualStart: MeetingCaptureMode = .call

    public static func stored(_ raw: String?) -> MeetingCaptureMode? {
        raw.flatMap(MeetingCaptureMode.init(rawValue:))
    }
}

// MARK: - 3. CONFIGURED DEFAULT
/// The stored default behind every meeting that has no mode of its own.
/// Automatic follows the meeting link rule; the other two override it.
public enum MeetingCaptureModeDefault: String, Codable, CaseIterable, Sendable {
    case automatic = "automatic"
    case call = "call"
    case inPerson = "in_person"

    public var label: String {
        switch self {
        case .automatic: return "Automatic"
        case .call: return "Live meeting"
        case .inPerson: return "In person"
        }
    }

    public var detail: String {
        switch self {
        case .automatic:
            return "Events with a meeting link record the call and your mic. Other events record your mic only."
        case .call:
            return "Every meeting records the call and your mic, speakers split."
        case .inPerson:
            return "Every meeting records the mic only."
        }
    }

    public func resolve(hasMeetingLink: Bool) -> MeetingCaptureMode {
        switch self {
        case .automatic:
            return MeetingCaptureMode.defaultForEvent(hasMeetingLink: hasMeetingLink)
        case .call:
            return .call
        case .inPerson:
            return .inPerson
        }
    }
}

// MARK: - 4. MODE SEGMENT
/// One stretch of a recording in a single mode, on the meeting clock.
public struct MeetingCaptureModeSegment: Codable, Equatable, Sendable {
    public var mode: MeetingCaptureMode
    public var start: TimeInterval
    public var end: TimeInterval

    public init(mode: MeetingCaptureMode, start: TimeInterval, end: TimeInterval) {
        self.mode = mode
        self.start = start
        self.end = end
    }

    public var duration: TimeInterval { max(0, end - start) }
}

// MARK: - 5. TRACE
/// The whole history of one recording's modes: what it started as and every
/// switch with its offset. Starting, switching and finishing are the only
/// transitions, and each one is a no-op where the answer is already true, so a
/// repeated tap on the mode control cannot open a second segment.
public struct MeetingCaptureModeTrace: Equatable, Sendable {
    public private(set) var initialMode: MeetingCaptureMode
    public private(set) var segments: [MeetingCaptureModeSegment]
    /// Start of the segment that is still recording; nil before start and after finish.
    private var openStart: TimeInterval?
    /// The mode recording right now. Derived from the segments alone it would
    /// read the last closed one, which is the mode the switch just left.
    private var currentMode: MeetingCaptureMode

    public init(mode: MeetingCaptureMode) {
        self.initialMode = mode
        self.segments = []
        self.openStart = nil
        self.currentMode = mode
    }

    /// The mode in force now: the open segment's, or the initial one before any switch.
    public var mode: MeetingCaptureMode { currentMode }

    /// Where the stretch that is recording now began, nil before start and after finish.
    public var openSegmentStart: TimeInterval? { openStart }

    /// Opens the first segment. A later call is ignored, so a repeated start
    /// cannot reset the clock and leave the earlier audio unattributed.
    public mutating func start(at offset: TimeInterval = 0) {
        guard openStart == nil, segments.isEmpty else { return }
        openStart = max(0, offset)
    }

    /// Closes the open segment and opens one in `mode` at `offset`.
    /// Returns false when nothing is recording or the mode is already in force.
    @discardableResult
    public mutating func switchTo(_ mode: MeetingCaptureMode, at offset: TimeInterval) -> Bool {
        guard mode != currentMode, let start = openStart else { return false }
        let boundary = max(offset, start)
        segments.append(MeetingCaptureModeSegment(mode: currentMode, start: start, end: boundary))
        currentMode = mode
        openStart = boundary
        return true
    }

    /// Closes the open segment at the end of the recording. Idempotent, so a
    /// stop that runs twice keeps one final segment.
    public mutating func finish(at offset: TimeInterval) {
        guard let start = openStart else { return }
        let end = max(offset, start)
        openStart = nil
        guard end > start else { return }
        segments.append(MeetingCaptureModeSegment(mode: currentMode, start: start, end: end))
    }

    /// Seconds recorded as a call before `time`. A call tap that first delivers at `time` missed
    /// exactly these, while a stretch in the room is left out of the system track anyway.
    public func callDuration(before time: TimeInterval) -> TimeInterval {
        var ranges = segments.filter { $0.mode == .call }.map { ($0.start, $0.end) }
        if currentMode == .call, let openStart { ranges.append((openStart, max(openStart, time))) }
        return ranges.reduce(0) { $0 + max(0, min($1.1, time) - $1.0) }
    }

    /// Segments worth storing: zero-length ones are dropped and neighbours in
    /// the same mode are merged, so the ledger names boundaries, not taps.
    public var storedSegments: [MeetingCaptureModeSegment] {
        var merged: [MeetingCaptureModeSegment] = []
        for segment in segments where segment.end > segment.start {
            if let previous = merged.last, previous.mode == segment.mode, previous.end == segment.start {
                merged[merged.count - 1].end = segment.end
            } else {
                merged.append(segment)
            }
        }
        return merged
    }

    public static func jsonString(_ segments: [MeetingCaptureModeSegment]) -> String? {
        let stored = segments.filter { $0.end > $0.start }
        guard stored.count > 1, let data = try? JSONEncoder().encode(stored) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// The stored ledger as JSON, or nil when the meeting never left one mode.
    public var jsonString: String? {
        Self.jsonString(storedSegments)
    }

    public static func decode(_ json: String?) -> [MeetingCaptureModeSegment] {
        guard let json, let data = json.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([MeetingCaptureModeSegment].self, from: data)) ?? []
    }

    /// Where a time inside the system track falls on the meeting clock. An
    /// in-person stretch records no call frames, so the call audio that follows
    /// sits earlier in the file than it did in the room.
    public func meetingTime(forSystemTrack time: TimeInterval) -> TimeInterval {
        var callAudioBefore: TimeInterval = 0
        var lastCallEnd: TimeInterval = 0
        for segment in storedSegments where segment.mode == .call {
            if time < callAudioBefore + segment.duration {
                return segment.start + (time - callAudioBefore)
            }
            callAudioBefore += segment.duration
            lastCallEnd = segment.end
        }
        return lastCallEnd
    }
}
