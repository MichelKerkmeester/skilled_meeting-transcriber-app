// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay Logic
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import MuesliCore

// MARK: - 1. LEAD TIME
/// How far before a meeting starts the overlay appears. The default is one minute.
enum MeetingNowLeadTime: String, Codable, CaseIterable, Sendable {
    case atStart = "at_start"
    case oneMinute = "one_minute"
    case threeMinutes = "three_minutes"
    case fiveMinutes = "five_minutes"

    static let standard: MeetingNowLeadTime = .oneMinute

    var seconds: TimeInterval {
        switch self {
        case .atStart: return 0
        case .oneMinute: return 60
        case .threeMinutes: return 3 * 60
        case .fiveMinutes: return 5 * 60
        }
    }

    var label: String {
        switch self {
        case .atStart: return "At start"
        case .oneMinute: return "1 minute before"
        case .threeMinutes: return "3 minutes before"
        case .fiveMinutes: return "5 minutes before"
        }
    }
}

// MARK: - 2. PHASE
/// Where a calendar event sits relative to the moment the policy is evaluated.
enum MeetingNowPhase: String, Equatable, Sendable {
    case before
    case started
    case ended
}

// MARK: - 3. CANDIDATE
/// One due meeting and the lines the overlay draws from it.
struct MeetingNowCandidate: Equatable, Sendable {
    let event: UnifiedCalendarEvent
    let phase: MeetingNowPhase
    let occurrenceKey: String
    let peopleLine: String?
    let timeLabel: String
    let otherMeetingCount: Int

    /// The action the configured default resolves to for this event. An event without a link
    /// resolves to Transcribe only through the same default-action rules as the notification panel.
    func primaryAction(for defaultAction: MeetingJoinDefaultAction) -> MeetingJoinDefaultAction {
        let hasLink = event.meetingURL != nil
        return defaultAction.resolved(hasJoinAndRecord: hasLink, hasJoinOnly: hasLink)
    }

    /// The actions beside the primary button; empty for an event without a link.
    func alternativeActions(for defaultAction: MeetingJoinDefaultAction) -> [MeetingJoinDefaultAction] {
        let hasLink = event.meetingURL != nil
        return defaultAction.availableAlternatives(hasJoinAndRecord: hasLink, hasJoinOnly: hasLink)
    }
}

// MARK: - 4. INTENTS
enum MeetingNowIntent: Equatable, Sendable {
    case escape
    case dismiss
    case snooze
    case joinAndRecord
    case joinOnly
    case recordOnly
}

/// What an overlay intent does. There is no stop-recording case, so Escape and Dismiss can never
/// end an established recording.
enum MeetingNowOverlayAction: Equatable, CaseIterable, Sendable {
    case dismissOverlay
    case snoozeOverlay
    case joinAndRecord
    case joinOnly
    case recordOnly
}

// MARK: - 5. POLICY
enum MeetingNowLogic {
    static let snoozeDuration: TimeInterval = 60

    /// The same id plus start epoch key the notification path uses for dedup and suppression.
    static func occurrenceKey(id: String, startDate: Date) -> String {
        "\(id)|\(Int(startDate.timeIntervalSince1970))"
    }

    /// The overlay maps every intent to an overlay action. Escape and Dismiss share the
    /// dismiss-only result whether or not a recording runs, so neither reaches the capture engine.
    static func action(for intent: MeetingNowIntent, isRecording: Bool) -> MeetingNowOverlayAction {
        switch intent {
        case .escape, .dismiss: return .dismissOverlay
        case .snooze: return .snoozeOverlay
        case .joinAndRecord: return .joinAndRecord
        case .joinOnly: return .joinOnly
        case .recordOnly: return .recordOnly
        }
    }

    static func phase(for event: UnifiedCalendarEvent, at now: Date) -> MeetingNowPhase {
        if now < event.startDate { return .before }
        if now < event.endDate { return .started }
        return .ended
    }

    /// The countdown before the start, "Starting now" through the first minute, then the time
    /// the meeting started. It stands on its own line, so it starts with a capital.
    static func timeLabel(startDate: Date, endDate: Date, now: Date) -> String {
        if now < startDate {
            let remaining = startDate.timeIntervalSince(now)
            if remaining >= 60 {
                return "Starts in \(Int(ceil(remaining / 60))) min"
            }
            return "Starts in \(max(1, Int(ceil(remaining)))) sec"
        }
        if now < endDate {
            let elapsed = now.timeIntervalSince(startDate)
            if elapsed < 60 { return "Starting now" }
            return "Started \(Int(elapsed / 60)) min ago"
        }
        return "Ended"
    }

    /// The platform a meeting link opens, so the card says where Join goes. A link on a host
    /// muesli does not recognize names nothing rather than guessing.
    static func platformName(for url: URL?) -> String? {
        guard let url, let platform = MeetingPlatform.detect(from: url) else { return nil }
        switch platform {
        case .zoom: return "Zoom"
        case .googleMeet: return "Google Meet"
        case .teams: return "Teams"
        case .slack: return "Slack"
        case .webex: return "Webex"
        case .facetime: return "FaceTime"
        }
    }

    /// Escape dismisses the overlay only when the key event belongs to the window that hosts it.
    /// The key monitor is app-wide, and Escape in another window keeps its own meaning there.
    static func consumesEscape(keyCode: UInt16, eventWindowNumber: Int?, hostWindowNumber: Int?) -> Bool {
        guard keyCode == 53, let eventWindowNumber, let hostWindowNumber else { return false }
        return eventWindowNumber == hostWindowNumber
    }

    static func timeRangeLabel(startDate: Date, endDate: Date) -> String {
        let start = startDate.formatted(date: .omitted, time: .shortened)
        let end = endDate.formatted(date: .omitted, time: .shortened)
        return "\(start) to \(end)"
    }

    /// The people line: attendee names, capped at four shown names plus a count. Email addresses
    /// are never drawn, even when a calendar supplies one as the display name.
    static func peopleLine(attendees: [CalendarAttendee], maximum: Int = 4) -> String? {
        guard maximum > 0 else { return nil }
        var names: [String] = []
        var seen = Set<String>()
        for attendee in attendees {
            let name = attendee.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, !name.contains("@") else { continue }
            guard seen.insert(name.lowercased()).inserted else { continue }
            names.append(name)
        }
        guard !names.isEmpty else { return nil }
        let shown = Array(names.prefix(maximum))
        let remaining = names.count - shown.count
        let joined = shown.joined(separator: ", ")
        return remaining > 0 ? "\(joined) + \(remaining) more" : joined
    }

    static func isEligible(
        _ event: UnifiedCalendarEvent,
        hiddenEventIDs: Set<String>,
        meetingLinksOnly: Bool,
        autoRecordMeetings: Bool
    ) -> Bool {
        if event.isAllDay { return false }
        if hiddenEventIDs.contains(event.id) { return false }
        if meetingLinksOnly && event.meetingURL == nil { return false }
        // Auto-record owns linked events and keeps its own prompt, so the overlay stays out.
        if autoRecordMeetings && event.meetingURL != nil { return false }
        return true
    }

    static func candidate(
        events: [UnifiedCalendarEvent],
        now: Date,
        leadTime: TimeInterval,
        hiddenEventIDs: Set<String> = [],
        dismissedKeys: Set<String> = [],
        snoozedUntil: [String: Date] = [:],
        isRecording: Bool = false,
        isStarting: Bool = false,
        meetingLinksOnly: Bool = false,
        autoRecordMeetings: Bool = false
    ) -> MeetingNowCandidate? {
        guard !isRecording, !isStarting else { return nil }
        let due = events.filter { event in
            guard isEligible(
                event,
                hiddenEventIDs: hiddenEventIDs,
                meetingLinksOnly: meetingLinksOnly,
                autoRecordMeetings: autoRecordMeetings
            ), event.endDate > now else { return false }
            let leadBoundary = event.startDate.addingTimeInterval(-leadTime)
            guard now >= leadBoundary else { return false }
            let key = occurrenceKey(id: event.id, startDate: event.startDate)
            if dismissedKeys.contains(key) { return false }
            if let until = snoozedUntil[key], until > now { return false }
            return true
        }
        guard !due.isEmpty else { return nil }
        // One overlay at a time: the earliest start first, and for a tie the one that ends first.
        let ordered = due.sorted { lhs, rhs in
            if lhs.startDate != rhs.startDate { return lhs.startDate < rhs.startDate }
            if lhs.endDate != rhs.endDate { return lhs.endDate < rhs.endDate }
            return lhs.id < rhs.id
        }
        let event = ordered[0]
        let eventPhase = phase(for: event, at: now)
        guard eventPhase != .ended else { return nil }
        return MeetingNowCandidate(
            event: event,
            phase: eventPhase,
            occurrenceKey: occurrenceKey(id: event.id, startDate: event.startDate),
            peopleLine: peopleLine(attendees: event.attendees),
            timeLabel: timeLabel(startDate: event.startDate, endDate: event.endDate, now: now),
            otherMeetingCount: ordered.count - 1
        )
    }

    /// Whether the overlay owns this occurrence for the scheduled-meeting panel. A due event, a
    /// dismissed occurrence and an active snooze all belong to the overlay while the overlay is on.
    static func ownsOccurrence(
        _ event: UnifiedCalendarEvent,
        now: Date,
        leadTime: TimeInterval,
        hiddenEventIDs: Set<String>,
        dismissedKeys: Set<String>,
        snoozedUntil: [String: Date],
        isRecording: Bool,
        isStarting: Bool,
        meetingLinksOnly: Bool,
        autoRecordMeetings: Bool,
        overlayEnabled: Bool
    ) -> Bool {
        guard overlayEnabled, !isRecording, !isStarting else { return false }
        guard isEligible(
            event,
            hiddenEventIDs: hiddenEventIDs,
            meetingLinksOnly: meetingLinksOnly,
            autoRecordMeetings: autoRecordMeetings
        ), event.endDate > now else { return false }
        let key = occurrenceKey(id: event.id, startDate: event.startDate)
        if dismissedKeys.contains(key) { return true }
        if let until = snoozedUntil[key], until > now { return true }
        return now >= event.startDate.addingTimeInterval(-leadTime)
    }

    /// The next future instant a timer must wake at: a lead boundary, a start, an end or a snooze
    /// expiry. It never returns a date in the past and returns nil when no boundary is pending.
    static func nextBoundary(
        events: [UnifiedCalendarEvent],
        now: Date,
        leadTime: TimeInterval,
        hiddenEventIDs: Set<String> = [],
        dismissedKeys: Set<String> = [],
        snoozedUntil: [String: Date] = [:],
        meetingLinksOnly: Bool = false,
        autoRecordMeetings: Bool = false
    ) -> Date? {
        var boundaries: [Date] = []
        for event in events {
            guard isEligible(
                event,
                hiddenEventIDs: hiddenEventIDs,
                meetingLinksOnly: meetingLinksOnly,
                autoRecordMeetings: autoRecordMeetings
            ), event.endDate > now else { continue }
            let key = occurrenceKey(id: event.id, startDate: event.startDate)
            if dismissedKeys.contains(key) { continue }
            if let until = snoozedUntil[key], until > now {
                if until < event.endDate { boundaries.append(until) }
                continue
            }
            let lead = event.startDate.addingTimeInterval(-leadTime)
            for boundary in [lead, event.startDate, event.endDate] where boundary > now {
                boundaries.append(boundary)
            }
        }
        return boundaries.min()
    }

    // MARK: - 6. CAPTURE, STATUS AND NO-LINK COPY

    /// "No meeting link", shown beside the time on an event that has no join link.
    static let noLinkLabel = "No meeting link"

    /// Whether the event carries a join link. Without one the overlay draws the no-link variant.
    static func hasMeetingLink(for candidate: MeetingNowCandidate) -> Bool {
        candidate.event.meetingURL != nil
    }

    /// The input sources the selected mode records, written under the named capture switch.
    static func sourceExplanation(for candidate: MeetingNowCandidate, captureMode: MeetingCaptureMode?) -> String {
        guard hasMeetingLink(for: candidate) else { return MeetingCaptureModeControl.microphoneOnlyExplanation }
        return MeetingCaptureModeControl.sourceExplanation(for: captureMode ?? .call)
    }

    /// The capture modes the overlay offers. An event without a link offers In person alone,
    /// with "Microphone only." as its consequence.
    static func captureModes(for candidate: MeetingNowCandidate) -> [MeetingCaptureMode] {
        hasMeetingLink(for: candidate) ? MeetingCaptureModeControl.order : [.inPerson]
    }

    /// The row that names the platform a join link opens, absent for a no-link event.
    static func showsPlatformRow(for candidate: MeetingNowCandidate) -> Bool {
        hasMeetingLink(for: candidate) && platformName(for: candidate.event.meetingURL) != nil
    }

    /// The single status line: the time label at the left and the event range at the right.
    static func statusLine(candidate: MeetingNowCandidate, now: Date) -> String {
        timeLabel(startDate: candidate.event.startDate, endDate: candidate.event.endDate, now: now)
    }

    /// A no-link badge beside the time, nil when the event has a link.
    static func noLinkBadge(for candidate: MeetingNowCandidate) -> String? {
        hasMeetingLink(for: candidate) ? nil : noLinkLabel
    }

    // MARK: - 7. ACTION WRAPPING AND STABLE SLOTS

    /// The ordered blocks of the card. The capture block always comes before the actions, so at
    /// narrow width the named modes and their consequence still precede the join decision.
    enum OverlayBlock: Equatable, Sendable {
        case status
        case title
        case platform
        case attendees
        case divider
        case capture
        case actions
    }

    /// The single ordered block list of the card. The capture block always precedes the
    /// actions at every width, so the named modes and their consequence still precede the
    /// join decision.
    static let blockOrder: [OverlayBlock] = [
        .status, .title, .platform, .attendees, .divider, .capture, .actions,
    ]

    /// Which row each action lands on when the available width cannot hold them all. Actions
    /// keep their order and wrap by measured width, so no action is squeezed or scrolled.
    static func actionRows(availableWidth: CGFloat, widths: [CGFloat], spacing: CGFloat) -> [[Int]] {
        var rows: [[Int]] = []
        var current: [Int] = []
        var used: CGFloat = 0
        for (index, width) in widths.enumerated() {
            let needed = current.isEmpty ? width : width + spacing
            if !current.isEmpty && used + needed > availableWidth {
                rows.append(current)
                current = [index]
                used = width
            } else {
                current.append(index)
                used += needed
            }
        }
        if !current.isEmpty { rows.append(current) }
        return rows
    }

    /// The vertical origin of the action group in the card. It depends only on the card
    /// geometry, never on whether the event has started, so the join target never moves across
    /// the start boundary.
    static var actionSlotOriginY: CGFloat {
        MeetingNowMetrics.inset
            + MeetingNowMetrics.statusRowHeight + MeetingNowMetrics.gap12
            + MeetingNowMetrics.titleHeight + MeetingNowMetrics.gap8
            + MeetingNowMetrics.platformRowHeight + MeetingNowMetrics.gap12
            + MeetingNowMetrics.peopleRowHeight + MeetingNowMetrics.dividerBlockSpacing * 2 + MeetingNowMetrics.hairline
            + MeetingNowMetrics.captureBlockHeight + MeetingNowMetrics.gap20
    }

    // MARK: - 8. ESCAPE LAYERING AND ANNOUNCEMENTS

    enum EscapeOutcome: Equatable, Sendable {
        case closePanel
        case dismissOverlay
        case passThrough
    }

    /// Escape closes an open action panel first, then dismisses the overlay only for the window
    /// that hosts it. A key event in another window keeps its own meaning.
    static func escapeOutcome(keyCode: UInt16, eventWindowNumber: Int?, hostWindowNumber: Int?,
                              panelOpen: Bool) -> EscapeOutcome {
        if panelOpen { return .closePanel }
        return consumesEscape(keyCode: keyCode, eventWindowNumber: eventWindowNumber,
                              hostWindowNumber: hostWindowNumber) ? .dismissOverlay : .passThrough
    }

    /// The text to announce for a status line, or nil when the line has not changed, so a
    /// once-a-second tick never repeats the same announcement.
    static func announcement(previous: String?, current: String) -> String? {
        previous == current ? nil : current
    }

    /// The text VoiceOver hears for the card: the status line and the title only, so recording
    /// actions never receive focus on appear.
    static func voiceOverEntry(status: String, title: String) -> String {
        "\(status). \(title)"
    }
}

/// The geometry of the approved Meeting board: a 472 point raised card with a 28 point inset,
/// a 20 point corner radius and 24 points of outer clearance, inside a 520 point minimum window.
enum MeetingNowMetrics {
    static let cardWidth: CGFloat = 472
    static let inset: CGFloat = 28
    static let cornerRadius: CGFloat = 20
    static let outerClearance: CGFloat = 24
    static let minimumWindowWidth: CGFloat = 520
    static let avatarSize: CGFloat = 22
    static let avatarFontSize: CGFloat = 8
    static let avatarOverlap: CGFloat = 6
    static let captureHeight: CGFloat = 26
    static let dividerBlockSpacing: CGFloat = 20
    static let gap8: CGFloat = 8
    static let gap12: CGFloat = 12
    static let gap20: CGFloat = 20
    static let hairline: CGFloat = 1
    static let statusRowHeight: CGFloat = 18
    static let titleHeight: CGFloat = 30
    static let platformRowHeight: CGFloat = 18
    static let peopleRowHeight: CGFloat = 22
    static let captureBlockHeight: CGFloat = 52
}
