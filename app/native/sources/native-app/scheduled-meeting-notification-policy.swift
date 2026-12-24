// ───────────────────────────────────────────────────────────────
// MODULE: Scheduled Meeting Notification Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

enum ScheduledMeetingNotificationPolicy {
    enum AutoRecordDecision: Equatable {
        case keepCurrentRecording
        case askBeforeRecording
        case startRecording
        case recordDetectedCall
    }

    static func autoRecordDecision(
        isRecording: Bool,
        hasDetectedCall: Bool,
        detectedCallMatchesEvent: Bool,
        hasCallAssertion: Bool?
    ) -> AutoRecordDecision {
        if isRecording { return .keepCurrentRecording }
        // A call in the event's own room is the meeting the user asked to record. Any other
        // live call may be a different conversation, so it still asks first.
        if hasDetectedCall && detectedCallMatchesEvent { return .recordDetectedCall }
        if hasDetectedCall || hasCallAssertion != false { return .askBeforeRecording }
        return .startRecording
    }

    /// Whether a detected call starts recording without the prompt. Calendar auto-record covers
    /// any platform once the call's room matches a running or imminent calendar event, so a late
    /// join past the start window is still recorded. A call matching no event keeps the prompt.
    static func shouldAutoRecordDetectedCall(
        autoRecordsCalendarMeetings: Bool,
        autoRecordsPlatform: Bool,
        matchesCalendarEvent: Bool,
        alreadyAttempted: Bool,
        isRecording: Bool,
        isShowingCalendarNotification: Bool
    ) -> Bool {
        guard !alreadyAttempted, !isRecording, !isShowingCalendarNotification else { return false }
        return autoRecordsPlatform || (autoRecordsCalendarMeetings && matchesCalendarEvent)
    }

    /// What a detected call is to the calendar.
    enum DetectedCallMatch: Equatable {
        /// The call of this meeting, which a calendar vouches for.
        case event(UnifiedCalendarEvent)
        case noEvent
        /// It is or may be the call of a hidden or already recorded meeting, which never starts a
        /// recording by itself.
        case doneMeeting
    }

    /// Finds the meeting that a detected call belongs to. In one room the running meeting comes first,
    /// then the one whose call is still going on, then the one about to start. A call that names no
    /// room is rather a meeting that runs on its service now than a done one before or after it.
    static func detectedCallMatch(
        _ call: MeetingCandidate, vouched: [UnifiedCalendarEvent], keys: CalendarMeetingKeys, now: Date = Date()
    ) -> DetectedCallMatch {
        let done = keys.done.filter { $0.start <= now.addingTimeInterval(DoneMeeting.earlyJoin) && !$0.isOver(at: now) }
        let doneHere = done.filter { $0.relation(to: call) == .same }
        if doneHere.contains(where: { $0.isRunning(at: now) }) { return .doneMeeting }
        let open = vouched.filter { !$0.isAllDay && $0.endDate > now && !keys.contains($0, in: \.recorded) }
        let here = open.filter {
            MeetingCalendarAssociation.matches(candidate: call, meetingURL: $0.meetingURL)
        }.sorted { $0.startDate < $1.startDate }
        if let running = here.first(where: { $0.startDate <= now }) { return .event(running) }
        if doneHere.contains(where: { $0.start <= now }) { return .doneMeeting }
        if let next = here.first(where: { $0.startDate < now.addingTimeInterval(300) }) { return .event(next) }
        // Without a link the call may be any meeting on its service, so the person decides.
        let maybe = done.filter { $0.relation(to: call) != .other }
        if maybe.contains(where: { $0.isRunning(at: now) || $0.relation(to: call) == .same }) { return .doneMeeting }
        return maybe.isEmpty || CalendarMeetings.mayBeRunning(call, in: open, at: now) ? .noEvent : .doneMeeting
    }

    /// The one meeting that has its recording once a call is recorded: the meeting whose room it is in.
    /// Without a clear room it is, in the order of `detectedCallMatch`, the meeting that runs on its
    /// service, and the one about to start only when none runs and no done one is still on. Marking both
    /// would leave the second one unrecorded.
    static func recordedMeeting(
        of call: MeetingCandidate, vouched: [UnifiedCalendarEvent], keys: CalendarMeetingKeys, now: Date = Date()
    ) -> UnifiedCalendarEvent? {
        if case .event(let own) = detectedCallMatch(call, vouched: vouched, keys: keys, now: now) { return own }
        // In the room of a done meeting, or of one that is not due yet, it is no other meeting's call.
        guard !keys.done.contains(where: { !$0.isOver(at: now) && $0.relation(to: call) == .same }),
              !vouched.contains(where: { MeetingCalendarAssociation.matches(candidate: call, meetingURL: $0.meetingURL) })
        else { return nil }
        let open = vouched.filter {
            !$0.isAllDay && $0.meetingURL != nil && $0.endDate > now && !keys.contains($0, in: \.recorded)
                && MeetingCalendarAssociation.relation(of: call, to: $0.meetingURL) == .possible
        }.sorted { $0.startDate < $1.startDate }
        if let running = open.first(where: { $0.startDate <= now }) { return running }
        if keys.done.contains(where: { $0.start <= now && !$0.isOver(at: now) && $0.relation(to: call) != .other }) { return nil }
        return open.first { $0.startDate < now.addingTimeInterval(300) }
    }

    /// The hidden or already recorded meeting that a call is part of, when it is no open one's: the one
    /// whose room it is in, then one that runs on its service, then one that is over but still on.
    static func doneMeeting(of call: MeetingCandidate, keys: CalendarMeetingKeys, now: Date) -> DoneMeeting? {
        let done = keys.done.filter { $0.start <= now && !$0.isOver(at: now) }
        let maybe = done.filter { $0.relation(to: call) == .possible }
        return done.first { $0.relation(to: call) == .same } ?? maybe.first { $0.isRunning(at: now) } ?? maybe.first
    }

    static func shouldNotifyAboutRecordingConflict(recordingRoom: String?, scheduledRoom: String?) -> Bool {
        guard let recordingRoom, let scheduledRoom else { return true }
        return recordingRoom != scheduledRoom
    }

    static let defaultLeadTime: TimeInterval = 0
    static let startPromptGracePeriod: TimeInterval = 90
    static let autoRecordGracePeriod: TimeInterval = 600

    static func upcomingCandidates(
        from events: [UnifiedCalendarEvent],
        now: Date,
        hiddenEventIDs: Set<String>,
        leadTime: TimeInterval = defaultLeadTime
    ) -> [UnifiedCalendarEvent] {
        guard leadTime > 0 else {
            return events
                .filter { event in
                    shouldShowStartTimePrompt(
                        for: event,
                        now: now,
                        hiddenEventIDs: hiddenEventIDs
                    )
                }
                .sorted { $0.startDate < $1.startDate }
        }

        let windowEnd = now.addingTimeInterval(leadTime)
        return events
            .filter { event in
                shouldShowUpcomingPrompt(
                    for: event,
                    now: now,
                    windowEnd: windowEnd,
                    hiddenEventIDs: hiddenEventIDs
                )
            }
            .sorted { $0.startDate < $1.startDate }
    }

    static func autoRecordCandidates(
        from events: [UnifiedCalendarEvent],
        now: Date,
        hiddenEventIDs: Set<String>,
        gracePeriod: TimeInterval = startPromptGracePeriod
    ) -> [UnifiedCalendarEvent] {
        // Auto-record follows the same joinable-meeting eligibility as scheduled prompts,
        // but it always waits until the event start window instead of using reminder lead time.
        // A grace period longer than the start prompt window never selects an ended event.
        events
            .filter { event in
                shouldShowStartTimePrompt(
                    for: event,
                    now: now,
                    hiddenEventIDs: hiddenEventIDs,
                    gracePeriod: gracePeriod
                ) && (gracePeriod <= startPromptGracePeriod || now < event.endDate)
            }
            .sorted { $0.startDate < $1.startDate }
    }

    static func lateAutoRecordEvents(
        from events: [UnifiedCalendarEvent],
        now: Date,
        hiddenEventIDs: Set<String>
    ) -> [UnifiedCalendarEvent] {
        // The recording conflict notice covers events inside the start prompt window. Events that started
        // before it but inside the auto-record window have no other handler, so a running recording marks them.
        autoRecordCandidates(
            from: events,
            now: now,
            hiddenEventIDs: hiddenEventIDs,
            gracePeriod: autoRecordGracePeriod
        )
        .filter { $0.startDate <= now.addingTimeInterval(-startPromptGracePeriod) }
    }

    static func shouldShowUpcomingPrompt(
        for event: UnifiedCalendarEvent,
        now: Date,
        windowEnd: Date,
        hiddenEventIDs: Set<String>
    ) -> Bool {
        guard isJoinableMeeting(event, hiddenEventIDs: hiddenEventIDs) else { return false }
        return event.startDate > now && event.startDate <= windowEnd
    }

    static func shouldShowStartTimePrompt(
        for event: UnifiedCalendarEvent,
        now: Date,
        hiddenEventIDs: Set<String>,
        gracePeriod: TimeInterval = startPromptGracePeriod
    ) -> Bool {
        guard isJoinableMeeting(event, hiddenEventIDs: hiddenEventIDs) else { return false }
        return event.startDate <= now && event.startDate > now.addingTimeInterval(-gracePeriod)
    }

    static func shouldShowStartingNowPrompt(meetingURL: URL?) -> Bool {
        meetingURL != nil
    }

    /// The meeting an earlier prompt or timer was about, also when another copy of it is shown now.
    static func startingNowCandidate(
        from events: [UnifiedCalendarEvent],
        eventID: String,
        title: String,
        startDate: Date,
        hiddenEventIDs: Set<String>
    ) -> UnifiedCalendarEvent? {
        CalendarMeetings.find(id: eventID, title: title, startDate: startDate, in: events)
            .flatMap { isJoinableMeeting($0, hiddenEventIDs: hiddenEventIDs) ? $0 : nil }
    }

    static func isJoinableMeeting(
        _ event: UnifiedCalendarEvent,
        hiddenEventIDs: Set<String>
    ) -> Bool {
        event.meetingURL != nil
            && !event.isAllDay
            && !hiddenEventIDs.contains(event.id)
    }
}

/// One recording and the one calendar meeting it counts for. The meeting is marked once the capture
/// runs, so a start that fails or is cancelled leaves nothing behind.
struct RecordedCall {
    /// How long detection may need to see a call once it looks at the microphone again.
    static let lookTime: TimeInterval = 15

    let startedAt: Date
    /// The call that was on when the recording began, if one was seen.
    let call: MeetingCandidate?
    /// Whether detection started the recording for that call.
    let isDetected: Bool
    /// What the calendars held then, for a call that is first seen after the recording.
    private let events: [UnifiedCalendarEvent]
    private let keys: CalendarMeetingKeys
    /// What detection looks for during the recording, as far as it knows it by now.
    var source: MeetingAutoStopSource?
    /// Whether detection has seen the call during the recording, so it still knows it afterwards. A link
    /// alone is not enough: a call in a desktop app has none and may never have matched it.
    var isFollowed: Bool { source?.hasObservedCandidate == true }
    private(set) var hasCaptured = false
    private(set) var endedAt: Date?
    private var meeting: UnifiedCalendarEvent?
    /// The meeting its call belongs to when that was done before. It is not marked again.
    private var again: DoneMeeting?
    private var isCounted = false
    private var asksUntil = Date.distantPast

    init(startedAt: Date, call: MeetingCandidate?, isDetected: Bool, meeting: UnifiedCalendarEvent?,
         vouched: [UnifiedCalendarEvent], keys: CalendarMeetingKeys) {
        (self.startedAt, self.call, self.isDetected, self.meeting) = (startedAt, call, isDetected, meeting)
        (events, self.keys) = (vouched, keys)
        if meeting == nil {
            again = call.flatMap { ScheduledMeetingNotificationPolicy.doneMeeting(of: $0, keys: keys, now: startedAt) }
        }
    }

    /// The meeting that has this recording, when only the recording can tell that its call goes on.
    var meetingByHand: UnifiedCalendarEvent? { isCounted && !isFollowed ? meeting : nil }
    /// The same for a meeting that was hidden or had a recording before this one.
    var doneMeetingByHand: DoneMeeting? { hasCaptured && !isCounted && !isFollowed ? again : nil }

    /// Returns the meeting to mark, once. A call that was joined long before its meeting counts for it
    /// from the start of that meeting on, when it is in the meeting's own room.
    mutating func count(room: String?, vouched: [UnifiedCalendarEvent], at now: Date) -> UnifiedCalendarEvent? {
        hasCaptured = true
        guard !isCounted, endedAt == nil else { return nil }
        if meeting == nil, let room {
            meeting = vouched.first { event in
                !event.isAllDay && event.startDate <= now && now < event.endDate
                    && event.meetingURL.flatMap { MeetingAutoStopSource(meetingURL: $0)?.normalizedURL } == room
            }
        }
        isCounted = meeting != nil
        return meeting
    }

    mutating func end(at now: Date) {
        endedAt = now
        asksUntil = now.addingTimeInterval(MeetingMonitor.cooldown + Self.lookTime)
    }

    /// Detection rests until then, after a discard or a dictation for longer than after a stop. It has
    /// not looked before that, so the time for a call starts there.
    mutating func detectionRests(until end: Date, at now: Date) {
        guard endedAt != nil, now <= asksUntil else { return }
        asksUntil = end.addingTimeInterval(Self.lookTime)
    }

    /// Whether a call that turns up after the recording was most likely the recorded one. It then asks
    /// instead of starting another recording by itself.
    func asks(about other: MeetingCandidate, at now: Date) -> Bool {
        guard endedAt != nil, !isFollowed, now <= asksUntil else { return false }
        // Started for a link, it is the call there, and not one that was on before the person joined.
        if let link = source?.normalizedURL {
            return MeetingCalendarAssociation.relation(of: other, to: URL(string: "https://\(link)")) != .other
        }
        return call.map { MeetingAutoStopPolicy.matches(candidate: other, source: MeetingAutoStopSource(candidate: $0)) } ?? true
    }

    /// The meeting to mark for a call that is first seen after the recording: the first one that was on
    /// during it and that the call fits, also when it has ended since. A hidden or already recorded
    /// meeting comes first as well, and then only a meeting in the call's own room still counts. Without
    /// any, the call is that of the hidden or recorded one.
    mutating func count(callAfterwards other: MeetingCandidate, vouched: [UnifiedCalendarEvent]) -> UnifiedCalendarEvent? {
        guard !isCounted, let endedAt else { return nil }
        let known = Set(vouched.map(CalendarAnswers.key))
        let all = vouched + events.filter { !known.contains(CalendarAnswers.key($0)) }
        func moments(_ starts: [Date]) -> [Date] { [startedAt] + starts.filter { $0 > startedAt && $0 <= endedAt }.sorted() }
        var isDoneOne = false
        for moment in moments(all.map(\.startDate)) {
            if let found = ScheduledMeetingNotificationPolicy.recordedMeeting(of: other, vouched: all, keys: keys, now: moment),
               found.startDate <= endedAt,
               !isDoneOne || MeetingCalendarAssociation.matches(candidate: other, meetingURL: found.meetingURL) {
                (meeting, isCounted) = (found, true)
                return found
            }
            isDoneOne = isDoneOne || keys.done.contains {
                switch $0.relation(to: other) {
                case .same: return $0.start <= moment && !$0.isOver(at: moment)
                case .possible: return $0.isRunning(at: moment)
                case .other: return false
                }
            }
        }
        for moment in moments(keys.done.map(\.start)) where again == nil {
            again = ScheduledMeetingNotificationPolicy.doneMeeting(of: other, keys: keys, now: moment)
        }
        return nil
    }
}
