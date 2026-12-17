// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("MeetingNowOverlayLogic")
struct MeetingNowOverlayLogicTests {
    @Test("meeting 59 seconds away is due and 61 seconds away is quiet")
    func leadBoundary() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let at59 = overlayEvent(id: "at-59", start: now.addingTimeInterval(59))
        let at61 = overlayEvent(id: "at-61", start: now.addingTimeInterval(61))
        let at60 = overlayEvent(id: "at-60", start: now.addingTimeInterval(60))
        #expect(MeetingNowLogic.candidate(events: [at59], now: now, leadTime: 60) != nil)
        #expect(MeetingNowLogic.candidate(events: [at61], now: now, leadTime: 60) == nil)
        #expect(MeetingNowLogic.candidate(events: [at60], now: now, leadTime: 60) != nil)
    }

    @Test("start and end labels switch from Starts in to Starting now to Started and Ended, each capitalised")
    func startAndEndLabels() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(42)
        let end = start.addingTimeInterval(1_800)
        let event = overlayEvent(id: "labels", start: start, duration: 1_800)
        let candidate = MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60)
        #expect(candidate?.phase == .before)
        #expect(candidate?.timeLabel == "Starts in 42 sec")
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: now).contains("Starts in"))
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: start) == "Starting now")
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: start.addingTimeInterval(60)) == "Started 1 min ago")
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: start.addingTimeInterval(125)) == "Started 2 min ago")
        #expect(MeetingNowLogic.phase(for: event, at: start.addingTimeInterval(5)) == .started)
        #expect(MeetingNowLogic.phase(for: event, at: end) == .ended)
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: end) == "Ended")
        #expect(MeetingNowLogic.timeRangeLabel(startDate: start, endDate: end)
            == "\(start.formatted(date: .omitted, time: .shortened)) to \(end.formatted(date: .omitted, time: .shortened))")
    }

    @Test("all-day, hidden, links-only and recording states yield no candidate")
    func eligibility() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(30)
        let allDay = overlayEvent(id: "all-day", start: start, isAllDay: true)
        let hidden = overlayEvent(id: "hidden", start: start)
        let noLink = overlayEvent(id: "no-link", start: start, url: nil)
        let linked = overlayEvent(id: "linked", start: start)
        #expect(MeetingNowLogic.candidate(events: [allDay], now: now, leadTime: 60) == nil)
        #expect(MeetingNowLogic.candidate(events: [hidden], now: now, leadTime: 60, hiddenEventIDs: ["hidden"]) == nil)
        #expect(MeetingNowLogic.candidate(events: [noLink], now: now, leadTime: 60, meetingLinksOnly: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, meetingLinksOnly: true) != nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, isRecording: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, isStarting: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, autoRecordMeetings: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [noLink], now: now, leadTime: 60, autoRecordMeetings: true) != nil)
    }

    @Test("no link event resolves to Transcribe only and an empty dropdown")
    func noLinkEventResolvesToTranscribeOnly() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let noLink = overlayEvent(id: "no-link", start: now.addingTimeInterval(30), url: nil)
        let candidate = MeetingNowLogic.candidate(events: [noLink], now: now, leadTime: 60)
        #expect(candidate != nil)
        #expect(candidate?.primaryAction(for: .joinAndRecord) == .recordOnly)
        #expect(candidate?.alternativeActions(for: .joinAndRecord).isEmpty == true)
        #expect(candidate?.primaryAction(for: .joinOnly) == .recordOnly)
        #expect(MeetingJoinDefaultAction.recordOnly.buttonLabel == "Transcribe only")
        let linked = overlayEvent(id: "linked", start: now.addingTimeInterval(30))
        let linkedCandidate = MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60)
        #expect(linkedCandidate?.primaryAction(for: .joinAndRecord) == .joinAndRecord)
        #expect(linkedCandidate?.alternativeActions(for: .joinAndRecord) == [.joinOnly, .recordOnly])
        #expect(linkedCandidate?.primaryAction(for: .joinOnly) == .joinOnly)
        #expect(linkedCandidate?.primaryAction(for: .recordOnly) == .recordOnly)
    }

    @Test("overlap shows one candidate with the earlier ending event and the other meeting count")
    func overlapShowsOneCandidateWithOtherCount() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(30)
        let long = overlayEvent(id: "long", start: start, duration: 1_800)
        let short = overlayEvent(id: "short", start: start, duration: 900)
        let candidate = MeetingNowLogic.candidate(events: [long, short], now: now, leadTime: 60)
        #expect(candidate?.event.id == "short")
        #expect(candidate?.otherMeetingCount == 1)
        let shortKey = MeetingNowLogic.occurrenceKey(id: short.id, startDate: short.startDate)
        let afterDismiss = MeetingNowLogic.candidate(
            events: [long, short],
            now: now,
            leadTime: 60,
            dismissedKeys: [shortKey]
        )
        #expect(afterDismiss?.event.id == "long")
        #expect(afterDismiss?.otherMeetingCount == 0)
    }

    @Test("back-to-back events swap the candidate at the boundary")
    func backToBackSwap() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let firstStart = now.addingTimeInterval(60)
        let first = overlayEvent(id: "first", start: firstStart, duration: 1_800)
        let secondStart = first.endDate
        let second = overlayEvent(id: "second", start: secondStart, duration: 1_800)
        let beforeBoundary = secondStart.addingTimeInterval(-10)
        let firstCandidate = MeetingNowLogic.candidate(events: [second, first], now: beforeBoundary, leadTime: 60)
        let atBoundary = MeetingNowLogic.candidate(events: [first, second], now: secondStart, leadTime: 60)
        #expect(firstCandidate?.event.id == "first")
        #expect(atBoundary?.event.id == "second")
        #expect(atBoundary?.phase == .started)
        #expect(firstCandidate?.occurrenceKey != atBoundary?.occurrenceKey)
    }

    @Test("reschedule makes a new occurrence key and a deleted event clears the candidate")
    func rescheduleAndDelete() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let originalStart = now.addingTimeInterval(30)
        let original = overlayEvent(id: "event", start: originalStart)
        let originalKey = MeetingNowLogic.occurrenceKey(id: original.id, startDate: original.startDate)
        #expect(MeetingNowLogic.candidate(events: [original], now: now, leadTime: 60, dismissedKeys: [originalKey]) == nil)
        let movedStart = now.addingTimeInterval(45)
        let moved = overlayEvent(id: "event", start: movedStart)
        let movedKey = MeetingNowLogic.occurrenceKey(id: moved.id, startDate: moved.startDate)
        #expect(movedKey != originalKey)
        #expect(MeetingNowLogic.candidate(events: [moved], now: now, leadTime: 60, dismissedKeys: [originalKey]) != nil)
        #expect(MeetingNowLogic.candidate(events: [], now: now, leadTime: 60) == nil)
    }

    @Test("the card names the platform a known link opens and nothing for an unknown host or no link")
    func platformNameForLink() {
        #expect(MeetingNowLogic.platformName(for: URL(string: "https://meet.google.com/abc-defg-hij")) == "Google Meet")
        #expect(MeetingNowLogic.platformName(for: URL(string: "https://acme.zoom.us/j/123")) == "Zoom")
        #expect(MeetingNowLogic.platformName(for: URL(string: "https://meet.example.com/abc-defg-hij")) == nil)
        #expect(MeetingNowLogic.platformName(for: nil) == nil)
    }

    @Test("people line caps at four names with a count, drops attendee emails and omits an empty list")
    func peopleLineAndAttendees() throws {
        let attendees = [
            overlayAttendee("Avery Quinn"),
            overlayAttendee("Jordan Vale"),
            overlayAttendee("Sam Ortega"),
            overlayAttendee("Riley Park"),
            overlayAttendee("Casey Moreno"),
            overlayAttendee("Morgan Tate"),
        ]
        let line = try #require(MeetingNowLogic.peopleLine(attendees: attendees))
        #expect(line == "Avery Quinn, Jordan Vale, Sam Ortega, Riley Park + 2 more")
        #expect(!line.contains("@"))
        let emailOnly = try #require(CalendarAttendee(
            identifier: "mailto:fixture@example.invalid",
            displayName: nil,
            emailAddress: "mailto:fixture@example.invalid"
        ))
        #expect(MeetingNowLogic.peopleLine(attendees: [emailOnly]) == nil)
        #expect(MeetingNowLogic.peopleLine(attendees: []) == nil)
        let event = overlayEvent(id: "people", start: Date(timeIntervalSinceReferenceDate: 1_000_030), attendees: attendees)
        let candidate = MeetingNowLogic.candidate(events: [event], now: Date(timeIntervalSinceReferenceDate: 1_000_000), leadTime: 60)
        #expect(candidate?.peopleLine == line)
    }

    @Test("overlay config decodes to its defaults and round-trips both settings")
    func configDefaultsAndRoundTrip() throws {
        let defaults = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(defaults.showMeetingNowOverlay)
        #expect(defaults.meetingNowLeadTime == .oneMinute)
        #expect(defaults.meetingNowLeadTime.seconds == 60)
        #expect(MeetingNowLeadTime.standard == .oneMinute)
        var config = defaults
        config.showMeetingNowOverlay = false
        config.meetingNowLeadTime = .threeMinutes
        let encoded = try JSONEncoder().encode(config)
        let json = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(json["meeting_now_overlay"] as? Bool == false)
        #expect(json["meeting_now_lead_time"] as? String == "three_minutes")
        let decoded = try JSONDecoder().decode(AppConfig.self, from: encoded)
        #expect(!decoded.showMeetingNowOverlay)
        #expect(decoded.meetingNowLeadTime == .threeMinutes)
    }
}

@Suite("MeetingNowOverlayLifecycle")
struct MeetingNowOverlayLifecycleTests {
    @Test("dismiss suppresses the occurrence until the event ends")
    func dismissSuppressesOccurrence() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let event = overlayEvent(id: "dismiss", start: now.addingTimeInterval(30), duration: 1_800)
        let key = MeetingNowLogic.occurrenceKey(id: event.id, startDate: event.startDate)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60) != nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60, dismissedKeys: [key]) == nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now.addingTimeInterval(120), leadTime: 60, dismissedKeys: [key]) == nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: event.endDate, leadTime: 60, dismissedKeys: [key]) == nil)
    }

    @Test("snooze hides the overlay for 60 seconds and brings it back while the event runs")
    func snoozeHidesFor60SecondsThenReturns() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(59)
        let event = overlayEvent(id: "snooze", start: start, duration: 1_800)
        let key = MeetingNowLogic.occurrenceKey(id: event.id, startDate: event.startDate)
        let snoozedUntil = now.addingTimeInterval(60)
        #expect(MeetingNowLogic.snoozeDuration == 60)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60) != nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60, snoozedUntil: [key: snoozedUntil]) == nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now.addingTimeInterval(30), leadTime: 60, snoozedUntil: [key: snoozedUntil]) == nil)
        let returned = MeetingNowLogic.candidate(events: [event], now: snoozedUntil, leadTime: 60, snoozedUntil: [key: snoozedUntil])
        #expect(returned != nil)
        #expect(returned?.phase == .started)
        let shortEvent = overlayEvent(id: "short", start: now.addingTimeInterval(30), duration: 20)
        let shortKey = MeetingNowLogic.occurrenceKey(id: shortEvent.id, startDate: shortEvent.startDate)
        #expect(MeetingNowLogic.candidate(
            events: [shortEvent],
            now: now.addingTimeInterval(55),
            leadTime: 60,
            snoozedUntil: [shortKey: snoozedUntil]
        ) == nil)
    }

    @Test("escape dismisses the overlay only and leaves an established recording running")
    func escapeLeavesRecordingRunning() {
        #expect(MeetingNowLogic.action(for: .escape, isRecording: true) == .dismissOverlay)
        #expect(MeetingNowLogic.action(for: .escape, isRecording: false) == .dismissOverlay)
        #expect(MeetingNowLogic.action(for: .dismiss, isRecording: true) == .dismissOverlay)
        #expect(MeetingNowLogic.action(for: .snooze, isRecording: true) == .snoozeOverlay)
        #expect(MeetingNowOverlayAction.allCases == [
            .dismissOverlay, .snoozeOverlay, .joinAndRecord, .joinOnly, .recordOnly,
        ])
    }

    @Test("escape is consumed only for the window that hosts the overlay")
    func escapeStaysInItsWindow() {
        #expect(MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: 7, hostWindowNumber: 7))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: 9, hostWindowNumber: 7))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: nil, hostWindowNumber: 7))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: 7, hostWindowNumber: nil))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 36, eventWindowNumber: 7, hostWindowNumber: 7))
    }
}

@Suite("MeetingNowOverlayTimer")
struct MeetingNowOverlayTimerTests {
    @Test("nextBoundary names the lead, start and end boundaries and never a past date")
    func nextBoundary() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let upcoming = overlayEvent(id: "upcoming", start: now.addingTimeInterval(120), duration: 1_800)
        let lead = MeetingNowLogic.nextBoundary(events: [upcoming], now: now, leadTime: 60)
        #expect(lead == upcoming.startDate.addingTimeInterval(-60))
        #expect((lead ?? now) > now)
        let soon = overlayEvent(id: "soon", start: now.addingTimeInterval(30), duration: 1_800)
        let start = MeetingNowLogic.nextBoundary(events: [soon], now: now, leadTime: 60)
        #expect(start == soon.startDate)
        #expect((start ?? now) > now)
        let running = overlayEvent(id: "running", start: now.addingTimeInterval(-60), duration: 660)
        let end = MeetingNowLogic.nextBoundary(events: [running], now: now, leadTime: 60)
        #expect(end == running.endDate)
        #expect((end ?? now) > now)
        let ended = overlayEvent(id: "ended", start: now.addingTimeInterval(-600), duration: 540)
        #expect(MeetingNowLogic.nextBoundary(events: [ended], now: now, leadTime: 60) == nil)
    }

    @Test("nextBoundary wakes at snooze expiry and skips dismissed occurrences")
    func nextBoundarySnoozeAndDismiss() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let running = overlayEvent(id: "running", start: now.addingTimeInterval(-60), duration: 660)
        let key = MeetingNowLogic.occurrenceKey(id: running.id, startDate: running.startDate)
        let snoozeBoundary = MeetingNowLogic.nextBoundary(
            events: [running],
            now: now,
            leadTime: 60,
            snoozedUntil: [key: now.addingTimeInterval(60)]
        )
        #expect(snoozeBoundary == now.addingTimeInterval(60))
        #expect(MeetingNowLogic.nextBoundary(
            events: [running],
            now: now,
            leadTime: 60,
            dismissedKeys: [key]
        ) == nil)
    }

    @Test("overlay ownership suppresses the scheduled panel for a due, dismissed or snoozed occurrence")
    func overlayOwnsOccurrence() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let due = overlayEvent(id: "due", start: now.addingTimeInterval(30))
        let key = MeetingNowLogic.occurrenceKey(id: due.id, startDate: due.startDate)
        func owns(
            event: UnifiedCalendarEvent = due,
            now moment: Date = now,
            dismissed: Set<String> = [],
            snoozed: [String: Date] = [:],
            recording: Bool = false,
            enabled: Bool = true
        ) -> Bool {
            MeetingNowLogic.ownsOccurrence(
                event,
                now: moment,
                leadTime: 60,
                hiddenEventIDs: [],
                dismissedKeys: dismissed,
                snoozedUntil: snoozed,
                isRecording: recording,
                isStarting: false,
                meetingLinksOnly: false,
                autoRecordMeetings: false,
                overlayEnabled: enabled
            )
        }
        #expect(owns())
        #expect(owns(dismissed: [key]))
        #expect(owns(snoozed: [key: now.addingTimeInterval(30)]))
        #expect(!owns(enabled: false))
        #expect(!owns(recording: true))
        #expect(!owns(event: overlayEvent(id: "later", start: now.addingTimeInterval(120))))
        #expect(!owns(now: due.endDate))
    }
}

private func overlayEvent(
    id: String,
    start: Date,
    duration: TimeInterval = 1_800,
    isAllDay: Bool = false,
    url: URL? = URL(string: "https://meet.example.com/abc-defg-hij"),
    attendees: [CalendarAttendee] = []
) -> UnifiedCalendarEvent {
    UnifiedCalendarEvent(
        id: id,
        title: "Fixture review",
        startDate: start,
        endDate: start.addingTimeInterval(duration),
        isAllDay: isAllDay,
        source: .eventKit,
        meetingURL: url,
        attendees: attendees
    )
}

private func overlayAttendee(_ name: String) -> CalendarAttendee {
    CalendarAttendee(identifier: "fixture-\(name)", displayName: name, emailAddress: nil)!
}
