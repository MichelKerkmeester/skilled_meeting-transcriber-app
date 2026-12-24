// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notification Controller Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import HeadlessPresentationTestSupport
import TranscriberCore
import SwiftUI
import Testing
import Vision
@testable import TranscriberApp

@Suite("MeetingNotificationController")
struct MeetingNotificationControllerTests {
    @Test("a due meeting now occurrence is owned by the overlay so the scheduled panel stays quiet")
    func meetingNowOverlaySuppressesScheduledPanel() {
        let now = Date(timeIntervalSinceReferenceDate: 4_000)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let event = unifiedCalendarEvent(id: "overlay-owned", startDate: now.addingTimeInterval(30), meetingURL: meetingURL)
        let key = MeetingNowLogic.occurrenceKey(id: event.id, startDate: event.startDate)
        func owns(
            dismissed: Set<String> = [],
            snoozed: [String: Date] = [:],
            enabled: Bool = true
        ) -> Bool {
            MeetingNowLogic.ownsOccurrence(
                event,
                now: now,
                leadTime: 60,
                hiddenEventIDs: [],
                dismissedKeys: dismissed,
                snoozedUntil: snoozed,
                isRecording: false,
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
        let otherKey = MeetingNowLogic.occurrenceKey(id: event.id, startDate: event.startDate.addingTimeInterval(60))
        #expect(owns(dismissed: [otherKey]))
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60, dismissedKeys: [otherKey])?.event.id == event.id)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60)?.event.id == event.id)
        let joinable = ScheduledMeetingNotificationPolicy.upcomingCandidates(
            from: [event], now: now, hiddenEventIDs: [], leadTime: 60
        )
        #expect(joinable.map(\.id) == [event.id])
    }

    @Test("a recently muted app cannot supply a cached calendar candidate")
    @MainActor
    func recentlyMutedCandidateIsCleared() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = makeTestConfigStore(supportDirectory: directory)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: DictationStore(databaseURL: directory.appendingPathComponent("test.db")),
            configStore: store
        )
        let candidate = MeetingCandidate(id: "zoom", platform: .zoom, appName: "Zoom", url: nil,
            evidence: [.audioInputProcess], startedAt: Date(), meetingTitle: nil, sourceBundleID: "us.zoom.xos")
        controller.testingCacheMeetingCandidate(candidate)
        #expect(controller.testingRecentMeetingCandidate() == candidate)
        controller.updateConfig { $0.mutedMeetingDetectionAppBundleIDs = ["us.zoom.xos"] }
        #expect(controller.testingRecentMeetingCandidate() == nil)
        controller.updateConfig { $0.mutedMeetingDetectionAppBundleIDs = [] }
        #expect(controller.testingRecentMeetingCandidate() == nil)
    }

    @Test("calendar auto-record preserves recordings and asks when a call may already be active")
    func autoRecordConflictDecision() {
        func decision(_ isRecording: Bool, _ hasDetectedCall: Bool, _ hasCallAssertion: Bool?,
                      matches: Bool = false) -> ScheduledMeetingNotificationPolicy.AutoRecordDecision {
            ScheduledMeetingNotificationPolicy.autoRecordDecision(
                isRecording: isRecording, hasDetectedCall: hasDetectedCall,
                detectedCallMatchesEvent: matches, hasCallAssertion: hasCallAssertion
            )
        }
        #expect(decision(true, true, true) == .keepCurrentRecording)
        #expect(decision(true, false, false) == .keepCurrentRecording)
        #expect(decision(false, true, false) == .askBeforeRecording)
        #expect(decision(false, false, true) == .askBeforeRecording)
        #expect(decision(false, false, nil) == .askBeforeRecording)
        #expect(decision(false, false, false) == .startRecording)
        #expect(decision(false, true, true, matches: true) == .recordDetectedCall)
        #expect(decision(false, true, nil, matches: true) == .recordDetectedCall)
        #expect(decision(true, true, true, matches: true) == .keepCurrentRecording)
        #expect(!ScheduledMeetingNotificationPolicy.shouldNotifyAboutRecordingConflict(
            recordingRoom: "meet.google.com/aaa-bbbb-ccc", scheduledRoom: "meet.google.com/aaa-bbbb-ccc"
        ))
        #expect(ScheduledMeetingNotificationPolicy.shouldNotifyAboutRecordingConflict(
            recordingRoom: nil, scheduledRoom: "meet.google.com/aaa-bbbb-ccc"
        ))
        #expect(ScheduledMeetingNotificationPolicy.shouldNotifyAboutRecordingConflict(
            recordingRoom: "zoom.us/j/123", scheduledRoom: "zoom.us/j/456"
        ))
    }
    @Test("a detected call that matches a calendar event records without a prompt when calendar auto-record is on")
    func detectedCallAutoRecordDecision() {
        func record(calendar: Bool = true, platform: Bool = false, matches: Bool = true, attempted: Bool = false,
                    recording: Bool = false, calendarPrompt: Bool = false) -> Bool {
            ScheduledMeetingNotificationPolicy.shouldAutoRecordDetectedCall(
                autoRecordsCalendarMeetings: calendar, autoRecordsPlatform: platform,
                matchesCalendarEvent: matches, alreadyAttempted: attempted,
                isRecording: recording, isShowingCalendarNotification: calendarPrompt
            )
        }
        #expect(record())
        #expect(!record(calendar: false))
        #expect(!record(matches: false))
        #expect(record(calendar: false, platform: true, matches: false))
        #expect(!record(recording: true))
        #expect(!record(attempted: true))
        #expect(!record(calendarPrompt: true))
    }

    @Test("A close callback can install the next notification callback")
    @MainActor
    func closePreservesNextCallback() {
        let controller = MeetingNotificationController()
        var nextClosed = false
        controller.onClose = { controller.onClose = { nextClosed = true } }
        controller.close()
        #expect(controller.onClose != nil)
        controller.close()
        #expect(nextClosed)
    }

    @Test("Slack candidates map to the Slack notification platform")
    func slackCandidateMapsToSlackNotificationPlatform() {
        #expect(MeetingPlatform(.slack) == .slack)
    }

    @Test("Unsupported candidate platforms do not get notification icons")
    func unsupportedCandidatePlatformsDoNotMapToNotificationPlatforms() {
        #expect(MeetingPlatform(.whatsApp) == nil)
        #expect(MeetingPlatform(.unknown) == nil)
    }

    @Test("Auto-dismiss without a dedicated handler still fires close cleanup")
    @MainActor
    func autoDismissWithoutHandlerFiresCloseCleanup() {
        #expect(MeetingNotificationController.suppressesCloseCallbackDuringAutoDismiss(hasAutoDismissHandler: false) == false)
    }

    @Test("Detection auto-dismiss owns its cleanup path")
    @MainActor
    func detectionAutoDismissOwnsCleanupPath() {
        #expect(MeetingNotificationController.suppressesCloseCallbackDuringAutoDismiss(hasAutoDismissHandler: true))
    }

    @Test("Auto-dismiss callback is skipped when hover pauses during fade-out")
    @MainActor
    func autoDismissCallbackSkippedWhenPausedDuringFadeOut() {
        #expect(MeetingNotificationController.firesAutoDismissCallbackAfterFade(wasDismissPaused: false))
        #expect(!MeetingNotificationController.firesAutoDismissCallbackAfterFade(wasDismissPaused: true))
    }

    @Test("Default join action arms the matching primary button")
    func defaultJoinActionArmsMatchingPrimaryButton() {
        #expect(MeetingJoinDefaultAction.joinAndRecord
            .resolved(hasJoinAndRecord: true, hasJoinOnly: true) == .joinAndRecord)
        #expect(MeetingJoinDefaultAction.joinOnly
            .resolved(hasJoinAndRecord: true, hasJoinOnly: true) == .joinOnly)
        #expect(MeetingJoinDefaultAction.recordOnly
            .resolved(hasJoinAndRecord: true, hasJoinOnly: true) == .recordOnly)
    }

    @Test("Join defaults fall back to transcribe only without a join link")
    func joinDefaultsFallBackToTranscribeOnlyWithoutJoinLink() {
        #expect(MeetingJoinDefaultAction.joinAndRecord
            .resolved(hasJoinAndRecord: false, hasJoinOnly: false) == .recordOnly)
        #expect(MeetingJoinDefaultAction.joinOnly
            .resolved(hasJoinAndRecord: false, hasJoinOnly: false) == .recordOnly)
        #expect(MeetingJoinDefaultAction.joinAndRecord
            .availableAlternatives(hasJoinAndRecord: false, hasJoinOnly: false).isEmpty)
    }

    @Test("Dropdown offers the two actions that are not armed")
    func dropdownOffersTheTwoActionsThatAreNotArmed() {
        #expect(MeetingJoinDefaultAction.joinAndRecord
            .availableAlternatives(hasJoinAndRecord: true, hasJoinOnly: true) == [.joinOnly, .recordOnly])
        #expect(MeetingJoinDefaultAction.recordOnly
            .availableAlternatives(hasJoinAndRecord: true, hasJoinOnly: true) == [.joinAndRecord, .joinOnly])
        #expect(MeetingJoinDefaultAction.joinOnly
            .availableAlternatives(hasJoinAndRecord: true, hasJoinOnly: true) == [.joinAndRecord, .recordOnly])
    }

    @Test("recording switches always offer join and transcribe or transcribe only")
    func switchActionsRespectDefaultWithoutOfferingJoinOnly() {
        for preferred in MeetingJoinDefaultAction.allCases {
            let primary = preferred.resolved(hasJoinAndRecord: true, hasJoinOnly: false)
            let alternatives = preferred.availableAlternatives(hasJoinAndRecord: true, hasJoinOnly: false)
            #expect(Set([primary] + alternatives) == Set([.joinAndRecord, .recordOnly]))
            #expect(!alternatives.contains(.joinOnly))
        }
    }

    @Test("Existing installs keep Join & transcribe as the default")
    func existingInstallsKeepJoinAndTranscribeAsDefault() throws {
        let config = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(config.meetingJoinDefaultAction == .joinAndRecord)
        #expect(MeetingJoinDefaultAction.fallback == .joinAndRecord)
    }

    @Test("Saved default action round-trips through config JSON")
    func savedDefaultActionRoundTripsThroughConfigJSON() throws {
        var config = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        config.meetingJoinDefaultAction = .recordOnly

        let encoded = try JSONEncoder().encode(config)
        let json = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(json["meeting_join_default_action"] as? String == "record_only")

        let decoded = try JSONDecoder().decode(AppConfig.self, from: encoded)
        #expect(decoded.meetingJoinDefaultAction == .recordOnly)
    }

    @Test("Join action labels say transcribe rather than record")
    func joinActionLabelsSayTranscribeRatherThanRecord() {
        #expect(MeetingJoinDefaultAction.joinAndRecord.buttonLabel == "Join & transcribe")
        #expect(MeetingJoinDefaultAction.joinOnly.buttonLabel == "Join only")
        #expect(MeetingJoinDefaultAction.recordOnly.buttonLabel == "Transcribe only")
    }

    @Test("Completion notification can show during recording but not over prompts")
    func completionNotificationAllowsRecordingButRequiresFreeNotificationSurface() {
        #expect(MeetingCompletionNotificationPolicy.shouldShow(
            hasPresentedMeetingCandidate: false,
            isShowingCalendarNotification: false,
            isMeetingNotificationVisible: false
        ))

        #expect(!MeetingCompletionNotificationPolicy.shouldShow(
            hasPresentedMeetingCandidate: true,
            isShowingCalendarNotification: false,
            isMeetingNotificationVisible: true
        ))

        #expect(!MeetingCompletionNotificationPolicy.shouldShow(
            hasPresentedMeetingCandidate: false,
            isShowingCalendarNotification: true,
            isMeetingNotificationVisible: true
        ))
    }

    @Test("The completion notification under the headless guard puts no window on the screen")
    @MainActor
    func completionNotificationStaysOffTheRealScreen() throws {
        try #require(TranscriberHeadlessPresentationIsActive())
        let absorbedBefore = TranscriberHeadlessPresentationAbsorbedOrderCount()
        let notification = MeetingNotificationController()
        defer { notification.close() }

        let shown = notification.show(title: "Transcription complete", subtitle: "headless guard",
            actionLabel: "View Notes", onStartRecording: {})

        #expect(shown)
        #expect(notification.isVisible)
        #expect(TranscriberHeadlessPresentationAbsorbedOrderCount() > absorbedBefore)
        // The WindowServer is the witness: no window of this process may be on screen
        // where it can be seen. A transparent window a click test orders in is not.
        let pid = ProcessInfo.processInfo.processIdentifier
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        let seen = windows.filter {
            ($0[kCGWindowOwnerPID as String] as? pid_t) == pid && ($0[kCGWindowAlpha as String] as? Double ?? 1) > 0
        }
        #expect(seen.isEmpty, "visible windows of the test process: \(seen)")
    }

    @Test("Scheduled meeting prompts require a joinable calendar event")
    func scheduledMeetingPromptsRequireJoinableCalendarEvent() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000)
        let windowEnd = now.addingTimeInterval(5 * 60)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!

        let joinable = unifiedCalendarEvent(
            id: "joinable",
            startDate: now.addingTimeInterval(60),
            meetingURL: meetingURL
        )
        let lunch = unifiedCalendarEvent(
            id: "lunch",
            startDate: now.addingTimeInterval(60),
            meetingURL: nil
        )
        let allDay = unifiedCalendarEvent(
            id: "all-day",
            startDate: now.addingTimeInterval(60),
            isAllDay: true,
            meetingURL: meetingURL
        )
        let hidden = unifiedCalendarEvent(
            id: "hidden",
            startDate: now.addingTimeInterval(60),
            meetingURL: meetingURL
        )
        let later = unifiedCalendarEvent(
            id: "later",
            startDate: now.addingTimeInterval(10 * 60),
            meetingURL: meetingURL
        )

        #expect(ScheduledMeetingNotificationPolicy.shouldShowUpcomingPrompt(
            for: joinable,
            now: now,
            windowEnd: windowEnd,
            hiddenEventIDs: []
        ))
        #expect(!ScheduledMeetingNotificationPolicy.shouldShowUpcomingPrompt(
            for: lunch,
            now: now,
            windowEnd: windowEnd,
            hiddenEventIDs: []
        ))
        #expect(!ScheduledMeetingNotificationPolicy.shouldShowUpcomingPrompt(
            for: allDay,
            now: now,
            windowEnd: windowEnd,
            hiddenEventIDs: []
        ))
        #expect(!ScheduledMeetingNotificationPolicy.shouldShowUpcomingPrompt(
            for: hidden,
            now: now,
            windowEnd: windowEnd,
            hiddenEventIDs: ["hidden"]
        ))
        #expect(!ScheduledMeetingNotificationPolicy.shouldShowUpcomingPrompt(
            for: later,
            now: now,
            windowEnd: windowEnd,
            hiddenEventIDs: []
        ))
    }

    @Test("Scheduled meeting prompt candidates are sorted")
    func scheduledMeetingPromptCandidatesAreSorted() {
        let now = Date(timeIntervalSinceReferenceDate: 2_000)
        let meetingURL = URL(string: "https://us02web.zoom.us/j/123456789")!
        let later = unifiedCalendarEvent(id: "later", startDate: now.addingTimeInterval(240), meetingURL: meetingURL)
        let sooner = unifiedCalendarEvent(id: "sooner", startDate: now.addingTimeInterval(60), meetingURL: meetingURL)
        let hidden = unifiedCalendarEvent(id: "hidden", startDate: now.addingTimeInterval(30), meetingURL: meetingURL)
        let personal = unifiedCalendarEvent(id: "personal", startDate: now.addingTimeInterval(45), meetingURL: nil)

        let candidates = ScheduledMeetingNotificationPolicy.upcomingCandidates(
            from: [later, personal, hidden, sooner],
            now: now,
            hiddenEventIDs: ["hidden"],
            leadTime: 5 * 60
        )

        #expect(candidates.map(\.id) == ["sooner", "later"])
    }

    @Test("Default scheduled prompts wait until meeting start")
    func defaultScheduledPromptsWaitUntilMeetingStart() {
        let now = Date(timeIntervalSinceReferenceDate: 2_500)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let beforeStart = unifiedCalendarEvent(id: "before", startDate: now.addingTimeInterval(60), meetingURL: meetingURL)
        let justStarted = unifiedCalendarEvent(id: "started", startDate: now.addingTimeInterval(-30), meetingURL: meetingURL)
        let stale = unifiedCalendarEvent(id: "stale", startDate: now.addingTimeInterval(-120), meetingURL: meetingURL)

        let candidates = ScheduledMeetingNotificationPolicy.upcomingCandidates(
            from: [beforeStart, justStarted, stale],
            now: now,
            hiddenEventIDs: []
        )

        #expect(candidates.map(\.id) == ["started"])
    }

    @Test("Auto-record candidates ignore reminder lead time")
    func autoRecordCandidatesIgnoreReminderLeadTime() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let beforeStart = unifiedCalendarEvent(id: "before", startDate: now.addingTimeInterval(5 * 60), meetingURL: meetingURL)
        let justStarted = unifiedCalendarEvent(id: "started", startDate: now.addingTimeInterval(-30), meetingURL: meetingURL)
        let noLink = unifiedCalendarEvent(id: "no-link", startDate: now.addingTimeInterval(-30), meetingURL: nil)

        let reminderCandidates = ScheduledMeetingNotificationPolicy.upcomingCandidates(
            from: [beforeStart, justStarted],
            now: now,
            hiddenEventIDs: [],
            leadTime: 5 * 60
        )
        let autoRecordCandidates = ScheduledMeetingNotificationPolicy.autoRecordCandidates(
            from: [beforeStart, justStarted, noLink],
            now: now,
            hiddenEventIDs: []
        )

        #expect(reminderCandidates.map(\.id) == ["before"])
        #expect(autoRecordCandidates.map(\.id) == ["started"])
    }

    @Test("Auto-record candidates accept a late start within the auto-record window")
    func autoRecordCandidatesAcceptLateStart() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let late = UnifiedCalendarEvent(
            id: "late",
            title: "late",
            startDate: now.addingTimeInterval(-180),
            endDate: now.addingTimeInterval(27 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )
        let noLink = UnifiedCalendarEvent(
            id: "no-link",
            title: "no-link",
            startDate: now.addingTimeInterval(-180),
            endDate: now.addingTimeInterval(27 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: nil
        )

        let wide = ScheduledMeetingNotificationPolicy.autoRecordCandidates(
            from: [late, noLink],
            now: now,
            hiddenEventIDs: [],
            gracePeriod: ScheduledMeetingNotificationPolicy.autoRecordGracePeriod
        )
        let narrow = ScheduledMeetingNotificationPolicy.autoRecordCandidates(
            from: [late, noLink],
            now: now,
            hiddenEventIDs: []
        )

        #expect(wide.map(\.id) == ["late"])
        #expect(narrow.isEmpty)
    }

    @Test("Auto-record candidates never include an event that has ended")
    func autoRecordCandidatesStopAtEventEnd() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let ended = UnifiedCalendarEvent(
            id: "ended",
            title: "ended",
            startDate: now.addingTimeInterval(-300),
            endDate: now.addingTimeInterval(-60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )

        let candidates = ScheduledMeetingNotificationPolicy.autoRecordCandidates(
            from: [ended],
            now: now,
            hiddenEventIDs: [],
            gracePeriod: ScheduledMeetingNotificationPolicy.autoRecordGracePeriod
        )

        #expect(candidates.isEmpty)
    }

    @Test("Auto-record candidates drop an event the second it ends and keep it one second before")
    func autoRecordCandidatesEndBoundaryIsExclusive() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let endsNow = UnifiedCalendarEvent(
            id: "ends-now",
            title: "ends-now",
            startDate: now.addingTimeInterval(-300),
            endDate: now,
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )
        let endsSoon = UnifiedCalendarEvent(
            id: "ends-soon",
            title: "ends-soon",
            startDate: now.addingTimeInterval(-300),
            endDate: now.addingTimeInterval(1),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )

        let candidates = ScheduledMeetingNotificationPolicy.autoRecordCandidates(
            from: [endsNow, endsSoon],
            now: now,
            hiddenEventIDs: [],
            gracePeriod: ScheduledMeetingNotificationPolicy.autoRecordGracePeriod
        )

        #expect(candidates.map(\.id) == ["ends-soon"])
    }

    @Test("Auto-record window excludes an event that started exactly 600 seconds ago")
    func autoRecordWindowBoundaryIsExclusive() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let justInside = UnifiedCalendarEvent(
            id: "inside",
            title: "inside",
            startDate: now.addingTimeInterval(-599),
            endDate: now.addingTimeInterval(30 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )
        let atEdge = UnifiedCalendarEvent(
            id: "edge",
            title: "edge",
            startDate: now.addingTimeInterval(-600),
            endDate: now.addingTimeInterval(30 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )

        let candidates = ScheduledMeetingNotificationPolicy.autoRecordCandidates(
            from: [justInside, atEdge],
            now: now,
            hiddenEventIDs: [],
            gracePeriod: ScheduledMeetingNotificationPolicy.autoRecordGracePeriod
        )

        #expect(candidates.map(\.id) == ["inside"])
    }

    @Test("The start prompt keeps its 90 second window")
    func startPromptKeepsNinetySecondWindow() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let inside = UnifiedCalendarEvent(
            id: "inside",
            title: "inside",
            startDate: now.addingTimeInterval(-89),
            endDate: now.addingTimeInterval(30 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )
        let outside = UnifiedCalendarEvent(
            id: "outside",
            title: "outside",
            startDate: now.addingTimeInterval(-91),
            endDate: now.addingTimeInterval(30 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )

        #expect(ScheduledMeetingNotificationPolicy.shouldShowStartTimePrompt(
            for: inside, now: now, hiddenEventIDs: []
        ))
        #expect(!ScheduledMeetingNotificationPolicy.shouldShowStartTimePrompt(
            for: outside, now: now, hiddenEventIDs: []
        ))
    }

    @Test("Late auto-record events include an event that started after the start prompt window")
    func lateAutoRecordEventsIncludeLateStart() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let late = UnifiedCalendarEvent(
            id: "late",
            title: "late",
            startDate: now.addingTimeInterval(-180),
            endDate: now.addingTimeInterval(27 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )

        let events = ScheduledMeetingNotificationPolicy.lateAutoRecordEvents(
            from: [late],
            now: now,
            hiddenEventIDs: []
        )

        #expect(events.map(\.id) == ["late"])
    }

    @Test("Late auto-record events start at 90 seconds and stop at 600 seconds")
    func lateAutoRecordEventsBoundaries() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        func event(_ id: String, startedSecondsAgo: TimeInterval) -> UnifiedCalendarEvent {
            UnifiedCalendarEvent(
                id: id,
                title: id,
                startDate: now.addingTimeInterval(-startedSecondsAgo),
                endDate: now.addingTimeInterval(30 * 60),
                isAllDay: false,
                source: .eventKit,
                meetingURL: meetingURL
            )
        }

        let events = ScheduledMeetingNotificationPolicy.lateAutoRecordEvents(
            from: [
                event("at-89", startedSecondsAgo: 89),
                event("at-90", startedSecondsAgo: 90),
                event("at-599", startedSecondsAgo: 599),
                event("at-600", startedSecondsAgo: 600)
            ],
            now: now,
            hiddenEventIDs: []
        )

        #expect(events.map(\.id) == ["at-599", "at-90"])
    }

    @Test("Late auto-record events never include an event that has ended")
    func lateAutoRecordEventsSkipEndedEvent() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let ended = UnifiedCalendarEvent(
            id: "ended",
            title: "ended",
            startDate: now.addingTimeInterval(-300),
            endDate: now.addingTimeInterval(-60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )

        let events = ScheduledMeetingNotificationPolicy.lateAutoRecordEvents(
            from: [ended],
            now: now,
            hiddenEventIDs: []
        )

        #expect(events.isEmpty)
    }

    @Test("Late auto-record events skip events without a join link and hidden events")
    func lateAutoRecordEventsRequireJoinableEvent() {
        let now = Date(timeIntervalSinceReferenceDate: 2_750)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let noLink = UnifiedCalendarEvent(
            id: "no-link",
            title: "no-link",
            startDate: now.addingTimeInterval(-180),
            endDate: now.addingTimeInterval(27 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: nil
        )
        let hidden = UnifiedCalendarEvent(
            id: "hidden",
            title: "hidden",
            startDate: now.addingTimeInterval(-180),
            endDate: now.addingTimeInterval(27 * 60),
            isAllDay: false,
            source: .eventKit,
            meetingURL: meetingURL
        )

        let events = ScheduledMeetingNotificationPolicy.lateAutoRecordEvents(
            from: [noLink, hidden],
            now: now,
            hiddenEventIDs: ["hidden"]
        )

        #expect(events.isEmpty)
    }

    @Test("A running recording marks only late events as handled")
    @MainActor
    func runningRecordingMarksLateEventsHandled() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = makeTestConfigStore(supportDirectory: directory)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: DictationStore(databaseURL: directory.appendingPathComponent("test.db")),
            configStore: store
        )
        let now = Date(timeIntervalSinceReferenceDate: 3_000)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let late = unifiedCalendarEvent(
            id: "late", startDate: now.addingTimeInterval(-300), meetingURL: meetingURL
        )
        let insidePromptWindow = unifiedCalendarEvent(
            id: "inside-window", startDate: now.addingTimeInterval(-60), meetingURL: meetingURL
        )
        let question = controller.calendarAnswers.ask(CalendarAnswers.macID, at: now, upTo: now.addingTimeInterval(3600))
        controller.calendarAnswers.settle(question, CalendarAccountFetchResult(events: [late, insidePromptWindow]))

        controller.markLateAutoRecordEventsHandled(now: now)

        #expect(controller.calendarKeys.contains(late, in: \.handled))
        #expect(!controller.calendarKeys.contains(insidePromptWindow, in: \.handled))
    }

    // MARK: Recordings that count for a calendar meeting

    /// A controller that may record by itself, with these events just read from the calendar.
    @MainActor
    private func makeRecordingController(_ directory: URL, _ events: [UnifiedCalendarEvent]) throws -> TranscriberController {
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try store.migrateIfNeeded()
        var config = AppConfig()
        config.hasCompletedOnboarding = true
        config.autoRecordMeetings = true
        config.autoRecordDetectedMeetingPlatforms = [MeetingCandidate.Platform.zoom.rawValue]
        config.soundEnabled = false
        let configStore = makeTestConfigStore(supportDirectory: directory)
        configStore.save(config)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore, downloadedBackendOptions: { [.parakeetEnglish] }
        )
        controller.testingPermissionSnapshot = .init(microphone: true, accessibility: true,
            inputMonitoring: true, systemAudio: true, screenRecording: true)
        controller.testingIndicator.presentsWindows = false
        answerCalendar(controller, events)
        return controller
    }

    @MainActor
    private func answerCalendar(_ controller: TranscriberController, _ events: [UnifiedCalendarEvent], at now: Date = Date()) {
        let question = controller.calendarAnswers.ask(CalendarAnswers.macID, at: now, upTo: now.addingTimeInterval(7200))
        controller.calendarAnswers.settle(question, CalendarAccountFetchResult(events: events))
    }

    /// Ends a recording before it opens a microphone. It must follow the start without a suspension.
    /// `countRecordedCall` before it stands for a capture that has begun, else the start was cancelled.
    @MainActor
    private func endRecording(_ controller: TranscriberController) async throws {
        controller.cancelMeetingPreparation()
        for _ in 0..<500 where controller.isMeetingRecording() { try await Task.sleep(for: .milliseconds(10)) }
        try #require(!controller.isMeetingRecording())
    }

    private func zoomCall(_ id: String, room: String? = nil) -> MeetingCandidate {
        MeetingCandidate(id: id, platform: .zoom, appName: "Zoom", url: room.map { "zoom.us/j/\($0)" },
                         evidence: [.audioInputProcess, .micActive], startedAt: Date(), meetingTitle: nil,
                         sourceBundleID: room == nil ? "us.zoom.xos" : "com.google.Chrome")
    }

    private func zoomMeeting(_ id: String, in seconds: TimeInterval, room: String) -> UnifiedCalendarEvent {
        unifiedCalendarEvent(id: id, startDate: Date().addingTimeInterval(seconds), meetingURL: URL(string: "https://zoom.us/j/\(room)"))
    }

    @Test("a recorded call without a link leaves no question to switch to its own meeting, and one for the next")
    @MainActor
    func recordedCallAsksNoSwitchToItsMeeting() async throws {
        for isBackToBack in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            let running = zoomMeeting("running", in: -1560, room: "111"), next = zoomMeeting("next", in: 240, room: "222")
            let controller = try makeRecordingController(directory, isBackToBack ? [running, next] : [next])
            // Nothing or another call was seen last. The meeting is that of the call that is recorded.
            if isBackToBack { controller.testingCacheMeetingCandidate(zoomCall("another", room: "999")) }
            let didStart = controller.testingAutoRecord(zoomCall("call"))
            #expect(didStart)
            controller.countRecordedCall()
            let own = isBackToBack ? running : next
            // `handled` is what the switch question at the start of a meeting looks at.
            #expect(controller.calendarKeys.contains(own, in: \.handled) && controller.calendarKeys.contains(own, in: \.recorded))
            #expect(controller.calendarKeys.contains(next, in: \.handled) == !isBackToBack)
            #expect(controller.calendarKeys.contains(next, in: \.recorded) == !isBackToBack)
            try await endRecording(controller)
        }
    }

    @Test("a meeting recorded by hand does not record again by itself while its call goes on")
    @MainActor
    func manualRecordingCountsForItsMeeting() async throws {
        for room in ["111", nil] {
            // Detection may have seen the call before the recording, or first sees it afterwards.
            for isSeenBefore in [true, false] {
                let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                defer { try? FileManager.default.removeItem(at: directory) }
                let meeting = zoomMeeting("meeting", in: -300, room: "111")
                let controller = try makeRecordingController(directory, [meeting])
                if isSeenBefore { controller.testingCacheMeetingCandidate(zoomCall("before", room: room)) }
                let didStart = controller.startMeetingRecordingForShortcuts()
                #expect(didStart)
                controller.countRecordedCall()
                #expect(controller.calendarKeys.contains(meeting, in: \.recorded) == isSeenBefore)
                #expect(controller.calendarKeys.contains(meeting, in: \.handled) == isSeenBefore)
                try await endRecording(controller)
                // The call goes on, and after a longer recording it has a new session.
                for session in ["after", "after a pause"] {
                    controller.testingMeetingActivity(zoomCall(session, room: room))
                    let recordsAgain = controller.testingAutoRecord(zoomCall(session, room: room))
                    #expect(!recordsAgain, "room \(room ?? "none"), seen before \(isSeenBefore), \(session)")
                }
                #expect(controller.calendarKeys.contains(meeting, in: \.recorded))
            }
        }
    }

    @Test("a call right after a recording by hand asks, and keeps a meeting that starts later unrecorded")
    @MainActor
    func callAfterManualRecordingAsks() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let next = zoomMeeting("next", in: 240, room: "222")
        let controller = try makeRecordingController(directory, [next])
        #expect(controller.startMeetingRecordingForShortcuts())
        controller.countRecordedCall()
        try await endRecording(controller)
        controller.testingMeetingActivity(zoomCall("call", room: "222"))
        let recordsByItself = controller.testingAutoRecord(zoomCall("call", room: "222"))
        #expect(!recordsByItself)
        #expect(!controller.calendarKeys.contains(next, in: \.recorded))
    }

    @Test("a different call after a recording by hand still records by itself")
    @MainActor
    func otherCallAfterManualRecordingRecords() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let meeting = zoomMeeting("meeting", in: -60, room: "111")
        let controller = try makeRecordingController(directory, [meeting])
        // A call in a room that no calendar knows.
        controller.testingCacheMeetingCandidate(zoomCall("other", room: "999"))
        #expect(controller.startMeetingRecordingForShortcuts())
        controller.countRecordedCall()
        #expect(!controller.calendarKeys.contains(meeting, in: \.recorded))
        try await endRecording(controller)
        controller.testingMeetingActivity(zoomCall("own", room: "111"))
        let didStart = controller.testingAutoRecord(zoomCall("own", room: "111"))
        controller.countRecordedCall()
        #expect(didStart && controller.calendarKeys.contains(meeting, in: \.recorded))
        try await endRecording(controller)
    }

    @Test("a call that goes on past the end of its recorded meeting starts nothing, also when the next one has begun")
    @MainActor
    func overrunningCallAfterManualRecordingAsks() async throws {
        for hasNext in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            // It ended ten minutes ago, and the recording that runs is still its own.
            let over = zoomMeeting("over", in: -2400, room: "111"), next = zoomMeeting("next", in: -60, room: "222")
            let controller = try makeRecordingController(directory, hasNext ? [over, next] : [over])
            let didStart = controller.startMeetingRecording(title: "over", calendarOccurrence: over.resolvedCalendarOccurrence)
            #expect(didStart)
            controller.countRecordedCall()
            #expect(controller.calendarKeys.contains(over, in: \.recorded))
            try await endRecording(controller)
            for session in hasNext ? ["after"] : ["after", "after a pause"] {
                controller.testingMeetingActivity(zoomCall(session))
                let recordsAgain = controller.testingAutoRecord(zoomCall(session))
                #expect(!recordsAgain, "next \(hasNext), \(session)")
            }
            #expect(!controller.calendarKeys.contains(next, in: \.recorded))
        }
    }

    @Test("a meeting recorded by hand twice starts nothing by itself while its call runs past its end")
    @MainActor
    func secondRecordingByHandKeepsItsMeetingOn() async throws {
        // The second recording is a new one, or the finished meeting is resumed.
        for isResumed in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            let meeting = zoomMeeting("meeting", in: -1200, room: "111")
            let controller = try makeRecordingController(directory, [meeting])
            controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
            controller.testingCacheMeetingCandidate(zoomCall("before"))
            let didStart = controller.startMeetingRecordingForShortcuts()
            #expect(didStart)
            controller.countRecordedCall()
            #expect(controller.calendarKeys.contains(meeting, in: \.recorded))
            try await endRecording(controller)

            controller.testingCacheMeetingCandidate(zoomCall("before"))
            if isResumed {
                let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
                let id = try store.insertMeeting(title: "meeting", calendarEventID: meeting.id, startTime: meeting.startDate, endTime: Date(),
                                                 rawTranscript: "First part", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
                                                 calendarOccurrence: meeting.resolvedCalendarOccurrence)
                controller.resumeFinishedMeeting(meetingID: id)
            } else {
                #expect(controller.startMeetingRecordingForShortcuts())
            }
            #expect(controller.testingHasMeetingCapture)
            controller.countRecordedCall()
            // The recording still runs ten minutes past the end, long after any call was seen.
            let later = meeting.endDate.addingTimeInterval(600)
            answerCalendar(controller, [], at: later)
            controller.countRecordedCall(now: later)
            try await endRecording(controller)
            controller.testingMeetingActivity(zoomCall("after"))
            let recordsAgain = controller.testingAutoRecord(zoomCall("after"))
            #expect(!recordsAgain, "resumed \(isResumed)")
            // Later the call has a new session, which the question right after the stop no longer covers.
            let recordsTheNextSession = controller.testingAutoRecord(zoomCall("after a pause"))
            #expect(!recordsTheNextSession, "resumed \(isResumed)")
        }
    }

    @Test("a desktop call goes on after a recording that was started for its link: it asks, and a call elsewhere records")
    @MainActor
    func desktopCallAfterALinkedRecordingAsks() async throws {
        for hasNext in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            // It ended ten minutes ago, and its call in the desktop app never matched the link.
            let over = zoomMeeting("over", in: -2400, room: "111"), next = zoomMeeting("next", in: -60, room: "222")
            let controller = try makeRecordingController(directory, hasNext ? [over, next] : [over])
            let link = try #require(over.meetingURL)
            let source = MeetingAutoStopSource(meetingURL: link, requiresExactRoomMatch: true)
            let didStart = controller.startMeetingRecording(title: "over", calendarOccurrence: over.resolvedCalendarOccurrence,
                                                            autoStopSource: source, startOrigin: .calendarRecordingSwitch)
            #expect(didStart)
            controller.countRecordedCall()
            #expect(controller.calendarKeys.contains(over, in: \.recorded))
            try await endRecording(controller)
            for session in hasNext ? ["after"] : ["after", "after a pause"] {
                controller.testingMeetingActivity(zoomCall(session))
                let recordsAgain = controller.testingAutoRecord(zoomCall(session))
                #expect(!recordsAgain, "next \(hasNext), \(session)")
            }
            #expect(!controller.calendarKeys.contains(next, in: \.recorded))
            controller.testingMeetingActivity(zoomCall("elsewhere", room: "999"))
            let recordsElsewhere = controller.testingAutoRecord(zoomCall("elsewhere", room: "999"))
            #expect(recordsElsewhere)
            try await endRecording(controller)
        }
    }

    @Test("a start that is cancelled before it captures leaves its meeting free to record")
    @MainActor
    func cancelledStartLeavesNoMarks() async throws {
        for isDetected in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            let meeting = zoomMeeting("meeting", in: 240, room: "111")
            let controller = try makeRecordingController(directory, [meeting])
            controller.testingCacheMeetingCandidate(zoomCall("call"))
            let didStart = isDetected ? controller.testingAutoRecord(zoomCall("call")) : controller.startMeetingRecordingForShortcuts()
            #expect(didStart)
            try await endRecording(controller)
            #expect(!controller.calendarKeys.contains(meeting, in: \.recorded))
            #expect(!controller.calendarKeys.contains(meeting, in: \.handled))
            controller.testingMeetingActivity(zoomCall("next session"))
            let recordsByItself = controller.testingAutoRecord(zoomCall("next session"))
            #expect(recordsByItself)
            try await endRecording(controller)
        }
    }

    /// One meeting that a connected account showed first, before the Mac has it as well.
    private func accountCopy(_ id: String, of event: UnifiedCalendarEvent, start: Date? = nil) -> UnifiedCalendarEvent {
        let start = start ?? event.startDate
        return UnifiedCalendarEvent(id: id, title: event.title, startDate: start, endDate: start.addingTimeInterval(30 * 60),
                                    isAllDay: false, source: .googleCalendar, calendarID: "primary",
                                    meetingURL: event.meetingURL, accountID: "google")
    }

    @MainActor
    private func answerAccount(_ controller: TranscriberController, _ events: [UnifiedCalendarEvent], at now: Date = Date()) {
        let question = controller.calendarAnswers.ask("google", at: now, upTo: now.addingTimeInterval(7200))
        controller.calendarAnswers.settle(question, CalendarAccountFetchResult(events: events))
    }

    @Test("a meeting that an account showed first is recorded with the guests of the Mac's copy")
    @MainActor
    func accountMeetingKeepsItsGuests() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        func guest(_ name: String) throws -> CalendarAttendee {
            try #require(CalendarAttendee(identifier: "\(name)@example.test", displayName: name, emailAddress: "\(name)@example.test"))
        }
        var mac = zoomMeeting("meeting", in: 240, room: "111")
        mac.attendees = [try guest("alice"), try guest("bob")]
        let account = accountCopy("account", of: mac)
        let controller = try makeRecordingController(directory, [])
        controller.calendarAnswers.keep(["google"])
        answerAccount(controller, [account])
        controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
        answerCalendar(controller, [mac])
        let listed = try #require(controller.calendarEventsToActOn().first)
        #expect(listed.id == "account")

        // A page made from the Mac's copy, before it had guests, follows the listed meeting until it starts.
        var early = mac
        early.attendees = []
        controller.createMeetingFromCalendarEvent(early, folderID: nil)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        let page = try #require(try store.meetingByCalendarOccurrence(mac.resolvedCalendarOccurrence))
        await controller.reconcilePendingCalendarAttendees(events: [listed])
        let invited = try await controller.meetingParticipants(meetingID: page.id)
        #expect(Set(invited.map(\.displayName)) == ["alice", "bob"])

        let didStart = controller.startMeetingRecording(title: listed.title, calendarOccurrence: listed.resolvedCalendarOccurrence)
        #expect(didStart)
        let recording = try #require(try store.meetingByCalendarOccurrence(listed.resolvedCalendarOccurrence))
        // Its notes keep the row when the start is cancelled.
        controller.updateMeetingManualNotes(id: recording.id, notes: "Agenda")
        try await endRecording(controller)
        let people = try await controller.meetingParticipants(meetingID: recording.id)
        #expect(Set(people.map(\.displayName)) == ["alice", "bob"])
    }

    @Test("a page made from an account's copy keeps its guests when the Mac's copy without any is listed")
    @MainActor
    func accountPageKeepsItsGuests() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let mac = zoomMeeting("meeting", in: 240, room: "111")
        var account = accountCopy("account", of: mac)
        account.attendees = [try #require(CalendarAttendee(identifier: "alice@example.test", displayName: "alice",
                                                           emailAddress: "alice@example.test"))]
        // The page is from before a restart. After that the Mac answers first, so its copy is the listed one.
        let controller = try makeRecordingController(directory, [mac])
        controller.createMeetingFromCalendarEvent(account, folderID: nil)
        controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
        controller.calendarAnswers.keep(["google"])
        answerAccount(controller, [account])
        let listed = try #require(controller.calendarEventsToActOn().first)
        #expect(listed.id == "meeting" && listed.attendees == account.attendees)

        await controller.reconcilePendingCalendarAttendees(events: [listed])
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        let page = try #require(try store.meetingByCalendarOccurrence(account.resolvedCalendarOccurrence))
        #expect(try await controller.meetingParticipants(meetingID: page.id).map(\.displayName) == ["alice"])

        let didStart = controller.startMeetingRecording(title: listed.title, calendarOccurrence: listed.resolvedCalendarOccurrence)
        #expect(didStart)
        let recording = try #require(try store.meetingByCalendarOccurrence(listed.resolvedCalendarOccurrence))
        controller.updateMeetingManualNotes(id: recording.id, notes: "Agenda")
        try await endRecording(controller)
        #expect(try await controller.meetingParticipants(meetingID: recording.id).map(\.displayName) == ["alice"])
    }

    private func guest(_ name: String) throws -> CalendarAttendee {
        try #require(CalendarAttendee(identifier: "\(name)@example.test", displayName: name, emailAddress: "\(name)@example.test"))
    }

    @Test("a start without the account takes no guests off a page, and the account's first answer does")
    @MainActor
    func pageKeepsItsGuestsUntilTheAccountAnswers() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let mac = zoomMeeting("meeting", in: 240, room: "111")
        let controller = try makeRecordingController(directory, [mac])
        // The page is from the Mac's copy, with the guest that only the account names.
        var listed = mac
        listed.attendees = [try guest("alice")]
        controller.createMeetingFromCalendarEvent(listed, folderID: nil)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        let page = try #require(try store.meetingByCalendarOccurrence(mac.resolvedCalendarOccurrence))
        func people() async throws -> [String] { try await controller.meetingParticipants(meetingID: page.id).map(\.displayName) }
        #expect(try await people() == ["alice"])

        // After a restart no calendar has said anything yet, and the account cannot be read.
        controller.calendarAnswers = CalendarAnswers()
        let google = CalendarAccount(id: "google", email: "me@example.test", provider: .google)
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [google])
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [mac] })
        controller.calendarAccountFetcher = { _, _, _ in throw URLError(.notConnectedToInternet) }
        let didRefresh = await controller.refreshUpcomingCalendarEvents {
            await controller.reconcilePendingCalendarAttendees(events: controller.appState.upcomingCalendarEvents)
        }
        #expect(didRefresh)
        #expect(controller.appState.upcomingCalendarEvents.map(\.id) == ["meeting"])
        #expect(try await people() == ["alice"])

        // The read of a later minute brings its answer. Meanwhile someone else was invited instead.
        var account = accountCopy("account", of: mac)
        account.attendees = [try guest("bob")]
        let answer = account
        controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(events: [answer]) }
        #expect(await controller.refreshUpcomingCalendarEvents())
        #expect(try await people() == ["bob"])
    }

    @Test("the page of one meeting in a series on the Mac follows its guests under another event ID or time")
    @MainActor
    func seriesPageFollowsItsGuests() async throws {
        for isMoved in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            let start = Date().addingTimeInterval(900)
            func meeting(_ id: String, at start: Date, guests: [String]) throws -> UnifiedCalendarEvent {
                var event = UnifiedCalendarEvent(id: id, title: "Standup", startDate: start, endDate: start.addingTimeInterval(1800),
                                                 isAllDay: false, source: .eventKit, calendarID: "mac")
                event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: id,
                                                                       seriesID: "s", originalStartTime: start)
                event.attendees = try guests.map(guest)
                return event
            }
            let first = try meeting("one", at: start, guests: ["alice"])
            let controller = try makeRecordingController(directory, [first])
            controller.createMeetingFromCalendarEvent(first, folderID: nil)
            let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
            let page = try #require(try store.meetingByCalendarOccurrence(first.resolvedCalendarOccurrence))

            answerCalendar(controller, [try meeting("two", at: isMoved ? start.addingTimeInterval(900) : start, guests: ["alice", "bob"])])
            let listed = try #require(controller.calendarEventsToActOn().first)
            #expect(listed.id == "two")
            await controller.reconcilePendingCalendarAttendees(events: [listed])
            #expect(try await controller.meetingParticipants(meetingID: page.id).map(\.displayName) == ["alice", "bob"])
            controller.createMeetingFromCalendarEvent(listed, folderID: nil)
            #expect(try store.recentMeetings(limit: 10).count == 1)
        }
    }

    @Test("the page of a series that moved on the Mac is stored under its new time and stays the only one")
    @MainActor
    func movedSeriesPageIsStoredAnew() async throws {
        // The series moves while the app is closed, or while it runs.
        for isRestarted in [true, false] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            func meeting(at start: Date) -> UnifiedCalendarEvent {
                var event = UnifiedCalendarEvent(id: "series", title: "Standup", startDate: start, endDate: start.addingTimeInterval(1800),
                                                 isAllDay: false, source: .eventKit, calendarID: "mac")
                event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                       seriesID: "s", originalStartTime: start)
                return event
            }
            // Both times lie on one day, also when the test runs around midnight.
            let start = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded(.down) + 5)
            let later = start.addingTimeInterval(600)
            let old = meeting(at: start)
            let moved = meeting(at: Calendar.current.isDate(later, inSameDayAs: start) ? later : start.addingTimeInterval(-600))
            let controller = try makeRecordingController(directory, [old])
            controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
            controller.createMeetingFromCalendarEvent(old, folderID: nil)
            let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
            let page = try #require(try store.meetingByCalendarOccurrence(old.resolvedCalendarOccurrence))

            if isRestarted {
                let next = try makeRecordingController(directory, [])
                next.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
                next.calendarAnswers = CalendarAnswers()
                try await expectPage(page.id, movesTo: moved, on: next, in: store)
            } else {
                try await expectPage(page.id, movesTo: moved, on: controller, in: store)
            }
        }
    }

    @MainActor
    private func expectPage(_ id: Int64, movesTo event: UnifiedCalendarEvent, on controller: TranscriberController,
                            in store: DictationStore) async throws {
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [event] })
        #expect(await controller.refreshUpcomingCalendarEvents())
        // Nothing but the stored time is left to know it by once the old time is over.
        #expect(try store.meeting(id: id)?.calendarOccurrence == event.resolvedCalendarOccurrence)
        controller.createMeetingFromCalendarEvent(event, folderID: nil)
        #expect(try store.recentMeetings(limit: 10).map(\.id) == [id])
    }

    @Test("the models picked for a meeting of a series on the Mac follow the series, with a page and without")
    @MainActor
    func movedSeriesKeepsItsModels() async throws {
        for (isRestarted, hasPage) in [(false, false), (false, true), (true, false), (true, true)] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            func meeting(at start: Date) -> UnifiedCalendarEvent {
                var event = UnifiedCalendarEvent(id: "series", title: "Standup", startDate: start, endDate: start.addingTimeInterval(1800),
                                                 isAllDay: false, source: .eventKit, calendarID: "mac")
                event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                       seriesID: "s", originalStartTime: start)
                return event
            }
            // Both times lie on one day, also when the test runs around midnight.
            let start = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded(.down) + 5)
            let later = start.addingTimeInterval(600)
            let old = meeting(at: start)
            let moved = meeting(at: Calendar.current.isDate(later, inSameDayAs: start) ? later : start.addingTimeInterval(-600))
            var controller = try makeRecordingController(directory, [old])
            controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
            let pick = MeetingModelChoice(finalID: MeetingFinalModel.local(.parakeetEnglish).id)
            controller.storeMeetingModelChoice(pick, for: .event(old))
            if hasPage { controller.createMeetingFromCalendarEvent(old, folderID: nil) }
            let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
            let page = try store.meetingByCalendarOccurrence(old.resolvedCalendarOccurrence)
            #expect((page != nil) == hasPage)

            if isRestarted {
                // The helper writes new settings, so the stored pick is handed over.
                let choices = controller.config.meetingModelChoices
                controller = try makeRecordingController(directory, [])
                controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
                controller.calendarAnswers = CalendarAnswers()
                controller.updateConfig { $0.meetingModelChoices = choices }
            }
            controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [moved] })
            // A prompt or automatic recording acts on the first answer, so the pick is there by then.
            var atFirstAnswer: MeetingModelChoice?
            let didRefresh = await controller.refreshUpcomingCalendarEvents {
                atFirstAnswer = atFirstAnswer ?? controller.config.meetingModelChoices.choice(for: .event(moved))
            }
            #expect(didRefresh && atFirstAnswer == pick)

            #expect(controller.meetingModelMenu(for: .event(moved)).hasOwnChoice)
            _ = controller.beginMeetingModels(occurrence: moved.resolvedCalendarOccurrence, eventID: moved.id)
            #expect(controller.meetingModels.stored == pick)
            if let page {
                let stored = try #require(try store.meeting(id: page.id))
                _ = controller.beginMeetingModels(occurrence: stored.calendarOccurrence, eventID: stored.calendarEventID, resuming: page.id)
                #expect(controller.meetingModels.stored == pick)
            }

            // Back at the default, the next answer does not bring the pick back.
            controller.storeMeetingModelChoice(nil, for: .event(moved))
            #expect(await controller.refreshUpcomingCalendarEvents())
            #expect(controller.config.meetingModelChoices.entries.isEmpty)
        }
    }

    /// The menu read its choice under the copy that was gone, so a pick for the live text dropped the final model.
    @Test("a model menu that is still open on another copy changes one side and keeps the other")
    @MainActor
    func openModelMenuKeepsBothSides() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let mac = zoomMeeting("meeting", in: 900, room: "111")
        let controller = try makeRecordingController(directory, [mac])
        controller.calendarAnswers.keep(["google"])
        answerAccount(controller, [accountCopy("account", of: mac)])
        controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
        let menu = controller.meetingModelMenu(for: .event(mac))
        let final = MeetingFinalModel.local(.parakeetEnglish)
        menu.onFinal(final)

        let moved = accountCopy("account", of: mac, start: mac.startDate.addingTimeInterval(3600))
        answerAccount(controller, [moved])
        #expect(controller.calendarEventsToActOn().map(\.id) == ["account"])
        menu.onLive(.off)
        let both = MeetingModelChoice(finalID: final.id, liveID: MeetingLiveModel.offID)
        #expect(controller.config.meetingModelChoices.choice(for: .event(moved)) == both)
        #expect(controller.config.meetingModelChoices.entries.count == 1)
        // Either copy starts with it, also for a meeting that was stored with the event's ID alone.
        _ = controller.beginMeetingModels(occurrence: mac.resolvedCalendarOccurrence, eventID: mac.id)
        #expect(controller.meetingModels.stored == both)
        _ = controller.beginMeetingModels(occurrence: nil, eventID: moved.id)
        #expect(controller.meetingModels.stored == both)
    }

    @Test("a page from the Mac's copy is the only one after an account reports a move first")
    @MainActor
    func movedMeetingGetsNoSecondPage() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let mac = zoomMeeting("meeting", in: 900, room: "111")
        let controller = try makeRecordingController(directory, [mac])
        controller.calendarAnswers.keep(["google"])
        answerAccount(controller, [accountCopy("account", of: mac)])
        controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
        controller.createMeetingFromCalendarEvent(mac, folderID: nil)

        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        let folderID = try store.createFolder(name: "Filed")
        let later = mac.startDate.addingTimeInterval(3600)
        answerAccount(controller, [accountCopy("account", of: mac, start: later)])
        // The Mac may still have the old time, or have caught up.
        for hasMacFollowed in [false, true] {
            if hasMacFollowed { answerCalendar(controller, [unifiedCalendarEvent(id: "meeting", startDate: later, meetingURL: mac.meetingURL)]) }
            let listed = try #require(controller.calendarEventsToActOn().first)
            controller.appState.upcomingCalendarEvents = [listed]
            #expect(listed.id == "account" && listed.startDate == later)
            controller.createMeetingFromCalendarEvent(listed, folderID: hasMacFollowed ? folderID : nil)
            #expect(try store.recentMeetings(limit: 10).count == 1)
        }
        #expect(try store.recentMeetings(limit: 10).first?.folderID == folderID)
        // Another meeting still gets its own page.
        controller.createMeetingFromCalendarEvent(zoomMeeting("other", in: 900, room: "222"), folderID: nil)
        #expect(try store.recentMeetings(limit: 10).count == 2)
    }

    @Test("a meeting set to In person starts that way after an account reports its move first")
    @MainActor
    func chosenCaptureModeSurvivesAMove() async throws {
        // The Mac may still have the old time when the recording starts, or have caught up.
        for hasMacFollowed in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            let mac = zoomMeeting("meeting", in: 240, room: "111")
            let controller = try makeRecordingController(directory, [mac])
            controller.calendarAnswers.keep(["google"])
            answerAccount(controller, [accountCopy("account", of: mac)])
            controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
            #expect(controller.appState.upcomingCalendarEvents.map(\.id) == ["meeting"])
            controller.setCaptureMode(.inPerson, forEventID: MeetingCaptureModeControl.choiceKey(for: mac))

            let later = mac.startDate.addingTimeInterval(900)
            answerAccount(controller, [accountCopy("account", of: mac, start: later)])
            controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
            if hasMacFollowed { answerCalendar(controller, [unifiedCalendarEvent(id: "meeting", startDate: later, meetingURL: mac.meetingURL)]) }
            let listed = try #require(controller.calendarEventsToActOn().first)
            #expect(listed.id == "account" && listed.startDate == later)
            // A prompt that opened before the move still names the Mac's copy.
            for event in [mac, listed] {
                #expect(controller.captureMode(forEventID: MeetingCaptureModeControl.choiceKey(for: event), hasMeetingLink: true) == .inPerson)
            }
            let didStart = controller.startMeetingRecording(title: listed.title, calendarOccurrence: listed.resolvedCalendarOccurrence,
                                                            hasMeetingLink: true)
            #expect(didStart)
            let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
            #expect(try store.meetingByCalendarOccurrence(listed.resolvedCalendarOccurrence)?.captureMode == .inPerson)
            // The choice goes once the capture runs, so a start that is cancelled keeps it for the next one.
            try await endRecording(controller)
            #expect(controller.captureMode(forEventID: MeetingCaptureModeControl.choiceKey(for: listed), hasMeetingLink: true) == .inPerson)
        }
    }

    @Test("a call recorded eight minutes early counts for the meeting in its room once that starts")
    @MainActor
    func earlyRecordedCallCountsForItsMeeting() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let meeting = zoomMeeting("meeting", in: 480, room: "111"), other = zoomMeeting("other", in: 480, room: "222")
        let controller = try makeRecordingController(directory, [meeting, other])
        let didStart = controller.testingAutoRecord(zoomCall("early", room: "111"))
        #expect(didStart)
        controller.countRecordedCall()
        #expect(!controller.calendarKeys.contains(meeting, in: \.recorded))
        let later = Date().addingTimeInterval(485)
        answerCalendar(controller, [meeting, other], at: later)
        controller.countRecordedCall(now: later)
        #expect(controller.calendarKeys.contains(meeting, in: \.recorded) && controller.calendarKeys.contains(meeting, in: \.handled))
        #expect(!controller.calendarKeys.contains(other, in: \.recorded))
        try await endRecording(controller)
    }

    @Test("detection says until when it rests")
    @MainActor
    func detectionSaysHowLongItRests() {
        let monitor = MeetingMonitor()
        var rests: [Date] = []
        monitor.onRestChanged = { rests.append($0) }
        let now = Date()
        monitor.suppressWhileActive()
        monitor.resumeAfterCooldown()
        monitor.resumeAfterDiscard(suppressingFor: 120)
        monitor.suppress(for: 600)
        #expect(rests.count == 4 && rests.first == .distantFuture)
        for (rest, seconds) in zip(rests.dropFirst(), [15, 120, 600] as [TimeInterval]) {
            #expect(abs(rest.timeIntervalSince(now) - seconds) < 5)
        }
    }

    @Test("a discard rests for its own event, and never until the next one in its series has ended")
    @MainActor
    func discardRestsForItsOwnEvent() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let now = Date()
        func occurrence(_ seconds: TimeInterval) -> UnifiedCalendarEvent {
            var event = unifiedCalendarEvent(id: "series", startDate: now.addingTimeInterval(seconds), meetingURL: URL(string: "https://zoom.us/j/111"))
            event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                   seriesID: "s", originalStartTime: event.startDate)
            return event
        }
        let first = occurrence(-600), next = occurrence(86_400)
        let controller = try makeRecordingController(directory, [first, next])
        controller.appState.upcomingCalendarEvents = controller.calendarEventsToActOn()
        controller.createMeetingFromCalendarEvent(first, folderID: nil)
        controller.createMeetingFromCalendarEvent(next, folderID: nil)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        let own = try #require(try store.meetingByCalendarOccurrence(first.resolvedCalendarOccurrence)).id
        // While it is on, the rest lasts until its end.
        #expect(abs(controller.detectionQuietAfterDiscard(ofMeeting: own, now: now) - 1200) < 1)
        // It overran and has left the calendar, which still has tomorrow's.
        let late = now.addingTimeInterval(1500)
        controller.appState.upcomingCalendarEvents = [next]
        #expect(controller.detectionQuietAfterDiscard(ofMeeting: own, now: late) == 120)
        // One that starts tomorrow says nothing about a call that is on now.
        let tomorrow = try #require(try store.meetingByCalendarOccurrence(next.resolvedCalendarOccurrence)).id
        #expect(controller.detectionQuietAfterDiscard(ofMeeting: tomorrow, now: late) == 120)
    }

    @Test("the end of the capture and a dictation do not cut the rest after a discard short, and the next recording ends it")
    @MainActor
    func discardRestOutlastsWhatEndsAfterIt() throws {
        let monitor = MeetingMonitor()
        monitor.resumeAfterDiscard(suppressingFor: 120)
        let end = try #require(monitor.restsUntil)
        #expect(abs(end.timeIntervalSinceNow - 120) < 5)
        // The capture has ended.
        monitor.resumeAfterCooldown()
        #expect(monitor.restsUntil == end)
        // A dictation starts and ends.
        monitor.suppressWhileActive()
        #expect(monitor.restsUntil == .distantFuture)
        monitor.resumeAfterCooldown()
        #expect(monitor.restsUntil == end)
        monitor.endDiscardRest()
        monitor.resumeAfterCooldown()
        let usual = try #require(monitor.restsUntil)
        #expect(abs(usual.timeIntervalSinceNow - 15) < 5)
    }

    @Test("Starting now scheduled prompts require a join link")
    func startingNowScheduledPromptsRequireJoinLink() {
        #expect(ScheduledMeetingNotificationPolicy.shouldShowStartingNowPrompt(
            meetingURL: URL(string: "https://teams.microsoft.com/l/meetup-join/abc")
        ))
        #expect(!ScheduledMeetingNotificationPolicy.shouldShowStartingNowPrompt(meetingURL: nil))
    }

    @Test("Starting now scheduled prompts revalidate current calendar event policy")
    func startingNowScheduledPromptsRevalidateCurrentCalendarEventPolicy() {
        let startDate = Date(timeIntervalSinceReferenceDate: 3_000)
        let meetingURL = URL(string: "https://meet.google.com/abc-defg-hij")!
        let joinable = unifiedCalendarEvent(id: "meeting", startDate: startDate, meetingURL: meetingURL)
        let hidden = unifiedCalendarEvent(id: "meeting", startDate: startDate, meetingURL: meetingURL)
        let noLink = unifiedCalendarEvent(id: "meeting", startDate: startDate, meetingURL: nil)
        let allDay = unifiedCalendarEvent(id: "meeting", startDate: startDate, isAllDay: true, meetingURL: meetingURL)
        let shifted = unifiedCalendarEvent(id: "meeting", startDate: startDate.addingTimeInterval(60), meetingURL: meetingURL)
        let rescheduled = unifiedCalendarEvent(id: "meeting", startDate: startDate.addingTimeInterval(600), meetingURL: meetingURL)

        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [joinable],
            eventID: "meeting",
            title: "Another copy",
            startDate: startDate,
            hiddenEventIDs: []
        ) == joinable)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [hidden],
            eventID: "meeting",
            title: "Another copy",
            startDate: startDate,
            hiddenEventIDs: ["meeting"]
        ) == nil)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [noLink],
            eventID: "meeting",
            title: "Another copy",
            startDate: startDate,
            hiddenEventIDs: []
        ) == nil)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [allDay],
            eventID: "meeting",
            title: "Another copy",
            startDate: startDate,
            hiddenEventIDs: []
        ) == nil)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [rescheduled],
            eventID: "meeting",
            title: "Another copy",
            startDate: startDate,
            hiddenEventIDs: []
        ) == nil)
        // A prompt set for one copy finds the meeting when another copy stands for it.
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [rescheduled, shifted], eventID: "gone", title: shifted.title, startDate: startDate, hiddenEventIDs: []
        ) == shifted)
    }

    @Test("the countdown shows a live count each second and offers Keep recording")
    func countdownLiveCountAndKeep() {
        var state = MeetingCountdownNoticeState(totalSeconds: 10)
        #expect(state.title == "Recording stops in 10 seconds")
        #expect(state.primaryActionLabel == "Keep recording")
        #expect(state.secondaryActionLabel == "Stop now")
        #expect(state.remainingSeconds == 10)
        #expect(state.isCounting)
        state.tick()
        #expect(state.remainingSeconds == 9)
        #expect(state.title == "Recording stops in 9 seconds")
        for _ in 0..<8 { state.tick() }
        #expect(state.isFinal)
        #expect(state.remainingSeconds == 1)
        state.tick()
        #expect(state.finished)
        #expect(state.remainingSeconds == 0)
    }

    @Test("Keep recording cancels the countdown and does not stop")
    func keepRecordingCancelsCountdown() {
        var state = MeetingCountdownNoticeState(totalSeconds: 10)
        state.tick()
        state.keepRecording()
        #expect(state.isCancelled)
        #expect(!state.isCounting)
        #expect(state.remainingSeconds == 0)
        state.tick()
        #expect(state.remainingSeconds == 0)
        #expect(!state.isCounting)
        state.extend(by: 10)
        #expect(state.isCounting)
    }

    @Test("Stop now stops at once")
    func stopNowStopsAtOnce() {
        let state = MeetingCountdownNoticeState(totalSeconds: 10)
        let chosen = state.secondaryActionLabel
        #expect(chosen == "Stop now")
        let stopsAtOnce = chosen == "Stop now"
        #expect(stopsAtOnce)
    }

    @Test("the last three seconds are final and announced")
    func countdownFinalSecondsAndAnnouncement() {
        var state = MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: 4)
        #expect(!state.isFinal)
        state.tick()
        #expect(state.isFinal)
        #expect(state.remainingSeconds == 3)
        #expect(state.announcement == "Recording stops in 3 seconds.")
        let last = MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: 1)
        #expect(last.isFinal)
        #expect(last.announcement == "Recording stops in 1 second.")
        let finished = MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: 0)
        #expect(!finished.isFinal)
        #expect(finished.announcement == "Recording stops now.")
    }

    @Test("the countdown notice runs its bar on the stop clock and hides the close button")
    @MainActor
    func countdownNoticeMatchesStopClock() throws {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        let shown = controller.showEndCountdown(totalSeconds: 20, onKeepRecording: {}, onStopNow: {})
        #expect(shown)
        #expect(controller.activeDismissDuration == 20)
        #expect(controller.countdownState?.remainingSeconds == 20)
        controller.updateEndCountdown(remainingSeconds: 10)
        #expect(controller.countdownState?.title == "Recording stops in 10 seconds")
        #expect(controller.callNoticeModel?.title == "Recording stops in 10 seconds")
        #expect(controller.callNoticeModel?.isFinal == false)
        #expect(controller.callNoticeModel?.progressFraction == 0.5)
        controller.updateEndCountdown(remainingSeconds: 2)
        #expect(controller.countdownState?.title == "Recording stops in 2 seconds")
        #expect(controller.callNoticeModel?.title == "Recording stops in 2 seconds")
        #expect(controller.callNoticeModel?.isFinal == true)
        #expect(controller.callNoticeModel?.secondaryActionLabel == "Stop now")
        #expect(controller.callNoticeModel?.primaryActionLabel == "Keep recording")
        #expect(controller.callNoticeModel?.showsClose == false)
        #expect(MeetingNotificationController.countdownProgressFraction(remaining: 10, total: 20) == 0.5)
        #expect(MeetingNotificationController.countdownProgressFraction(remaining: 0, total: 20) == 0)
        let model = TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 10, totalSeconds: 20, showsClose: false)
        let preview = MeetingNotificationController.previewCard(MeetingNotificationCardPreview(
            title: model.title, subtitle: model.message,
            primaryActionLabel: model.primaryActionLabel ?? "", secondaryActionLabel: model.secondaryActionLabel,
            showsCloseButton: false, notice: model
        ))
        let hosting = try #require(preview as? NSHostingView<TranscriberCallNotice>)
        #expect(hosting.fittingSize.width > 0 && hosting.fittingSize.height > 0)
        let renderer = ImageRenderer(content: hosting.rootView)
        renderer.scale = 2
        let image = try #require(renderer.nsImage)
        let tiff = try #require(image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: tiff))
        let cgImage = try #require(bitmap.cgImage)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: cgImage).perform([request])
        let recognized = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        let stopIndex = try #require(recognized.firstIndex(of: "Stop now"), "rendered: \(recognized)")
        let keepIndex = try #require(recognized.firstIndex(of: "Keep recording"), "rendered: \(recognized)")
        #expect(stopIndex < keepIndex)
        #expect(model.secondaryActionLabel == "Stop now")
        #expect(model.primaryActionLabel == "Keep recording")
    }

    @Test("an advisory notice keeps the caller's own subtitle for the scheduled-end notice")
    @MainActor
    func advisoryNoticeKeepsCallerSubtitle() {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        let subtitle = "Design review may still be ongoing. Stop when finished."
        let shown = controller.show(
            title: "Scheduled time ended",
            subtitle: subtitle,
            actionLabel: TranscriberCallNoticeLogic.stopRecordingLabel,
            dismissAfter: 45,
            onStartRecording: {},
            noticeKind: .advisory
        )
        #expect(shown)
        #expect(controller.callNoticeModel?.kind == .advisory)
        #expect(controller.callNoticeModel?.title == "Scheduled time ended")
        #expect(controller.callNoticeModel?.message == subtitle)
        #expect(controller.callNoticeModel?.primaryActionLabel == "Stop recording")
    }

    /// Fails when the question about a quiet meeting offers only Stop, so that Close is the one way
    /// to say that it goes on.
    @Test("the inactivity question offers Keep recording beside Stop recording")
    @MainActor
    func inactivityQuestionHasBothAnswers() {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        let shown = controller.show(
            title: TranscriberCallNoticeLogic.transcriptInactivityTitle,
            subtitle: TranscriberCallNoticeLogic.transcriptInactivityMessage,
            actionLabel: TranscriberCallNoticeLogic.stopRecordingLabel,
            dismissAfter: 45,
            onStartRecording: {},
            secondaryActionLabel: TranscriberCallNoticeLogic.keepRecordingLabel,
            onSecondaryAction: {},
            noticeKind: .advisory
        )
        #expect(shown)
        #expect(controller.callNoticeModel?.line == "Recording · no speech for a while")
        #expect(controller.callNoticeModel?.primaryActionLabel == "Stop recording")
        #expect(controller.callNoticeModel?.secondaryActionLabel == "Keep recording")
        #expect(controller.callNoticeModel?.showsClose == true)
    }

    @Test("a countdown or Undo notice without its model is rejected rather than drawn as advisory")
    @MainActor
    func kindWithoutModelIsRejected() {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        for kind in [TranscriberCallNoticeKind.countdown, .undo] {
            let shown = controller.show(
                title: "Meeting stopped",
                subtitle: "Undo resumes this meeting.",
                actionLabel: TranscriberCallNoticeLogic.undoActionLabel,
                onStartRecording: {},
                noticeKind: kind
            )
            #expect(!shown)
            #expect(controller.callNoticeModel == nil)
            #expect(controller.callNoticeKind == nil)
            #expect(!controller.isVisible)
        }
    }

    @Test("a prompt with a join link is drawn by the notice card with its split button and the Record as menu")
    @MainActor
    func meetingPromptIsANotice() throws {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        let shown = controller.show(
            title: "Meeting starting now",
            subtitle: "Quillet design review",
            meetingURL: URL(string: "https://meet.google.com/abc-defg-hij"),
            onStartRecording: {},
            onJoinAndRecord: {},
            onJoinOnly: {},
            captureMode: .call,
            onCaptureModeChange: { _ in }
        )
        #expect(shown)
        let prompt = try #require(controller.prompt)
        #expect(prompt.model.kind == .prompt)
        #expect(prompt.model.primaryActionLabel == "Join & transcribe")
        #expect(prompt.model.secondaryActionLabel == nil)
        #expect(prompt.armedAction == .joinAndRecord)
        #expect(prompt.model.showsClose)
        #expect(!TranscriberCallNoticeLogic.showsTimedStrip(.prompt))
        #expect(controller.callNoticeModel == nil)
    }

    @Test("a meeting prompt shows the meeting, its state and time, and a join that names the platform")
    @MainActor
    func meetingPromptWords() throws {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let time = TranscriberCallNoticeLogic.timeLabel(start: start, end: start.addingTimeInterval(1_500))
        #expect(controller.show(
            title: "Quillet design review",
            subtitle: time,
            state: TranscriberCallNoticeLogic.startState(start: start, now: start),
            meetingURL: URL(string: "https://meet.google.com/abc-defg-hij"),
            defaultAction: .joinOnly,
            onStartRecording: {},
            onJoinAndRecord: {},
            onJoinOnly: {}
        ))
        let prompt = try #require(controller.prompt)
        #expect(prompt.model.title == "Quillet design review")
        #expect(prompt.model.line == "now · \(time)")
        #expect(prompt.model.primaryActionLabel == "Join Google Meet")
        #expect(prompt.armedAction == .joinOnly)
    }

    @Test("a prompt without a link keeps its one or two answers and no split button")
    @MainActor
    func promptWithoutALinkHasPlainAnswers() throws {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        #expect(controller.show(title: "Meeting detected", subtitle: "Zoom call", onStartRecording: {}))
        #expect(controller.prompt?.armedAction == nil)
        #expect(controller.prompt?.model.primaryActionLabel == "Start transcribing")
        #expect(controller.show(title: "Switch recording?", subtitle: "Weekly sync", actionLabel: "Switch",
                                onStartRecording: {}, secondaryActionLabel: "Keep current",
                                onSecondaryAction: {}))
        #expect(controller.prompt?.model.secondaryActionLabel == "Keep current")
    }

    @Test("Keep recording stands last in every notice that has it")
    func keepRecordingStandsLast() {
        let inactivity = TranscriberCallNoticeLogic.advisoryModel(
            secondaryActionLabel: TranscriberCallNoticeLogic.keepRecordingLabel)
        #expect(inactivity.drawsPrimaryFirst)
        let countdown = TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 10, totalSeconds: 10)
        #expect(!countdown.drawsPrimaryFirst)
        #expect(countdown.primaryActionLabel == TranscriberCallNoticeLogic.keepRecordingLabel)
    }

    @Test("call-end notices map the tracked source to its platform icon")
    func callEndNoticePlatformIcon() {
        let slack = MeetingCandidate(
            id: "slack", platform: .slack, appName: "Slack", url: nil, evidence: [],
            startedAt: Date(), meetingTitle: nil, sourceBundleID: "com.tinyspeck.slackmacgap"
        )
        #expect(MeetingPlatform.callEndSource(MeetingAutoStopSource(candidate: slack)) == .slack)
        let meet = MeetingCandidate(
            id: "meet", platform: .googleMeet, appName: "Google Chrome",
            url: "https://meet.google.com/abc-defg-hij", evidence: [], startedAt: Date(),
            meetingTitle: nil, sourceBundleID: "com.google.Chrome"
        )
        #expect(MeetingPlatform.callEndSource(MeetingAutoStopSource(candidate: meet)) == .googleMeet)
        let facetime = MeetingCandidate(
            id: "facetime", platform: .facetime, appName: "FaceTime", url: nil, evidence: [],
            startedAt: Date(), meetingTitle: nil, sourceBundleID: "com.apple.FaceTime"
        )
        #expect(MeetingPlatform.callEndSource(MeetingAutoStopSource(candidate: facetime)) == .facetime)
        #expect(MeetingPlatform.callEndSource(nil) == nil)
        let other = MeetingAutoStopSource(meetingURL: URL(string: "https://meet.google.com/abc-defg-hij")!)
        #expect(MeetingPlatform.callEndSource(other) == nil)
    }

    @Test("the post-stop undo notice shows after the stop with Undo")
    func postStopUndoShowsAfterStop() {
        let stopAt = Date(timeIntervalSince1970: 1_800_000_000)
        let notice = MeetingPostStopUndoNotice(stopAt: stopAt, shownAt: stopAt.addingTimeInterval(0.05))
        #expect(notice.title == "Meeting stopped")
        #expect(notice.subtitle == "Undo resumes this meeting.")
        #expect(notice.actionLabel == "Undo")
        #expect(notice.wasShownAfterStop)
        #expect(!notice.wasShownBeforeStop)
        #expect(notice.isAvailable(at: stopAt.addingTimeInterval(1)))
        #expect(!notice.isAvailable(at: stopAt.addingTimeInterval(30)))
    }

    @Test("holding the Undo notice holds its clock, and letting go runs it from there")
    @MainActor
    func undoClockStopsWhileHeld() {
        let controller = MeetingNotificationController()
        defer { controller.close() }
        var now = Date(timeIntervalSinceReferenceDate: 1_000)
        controller.now = { now }
        #expect(controller.showPostStopUndo(dismissAfter: 15, onUndo: {}))
        now += 6
        controller.refreshUndoRemaining()
        #expect(controller.callNoticeModel?.remainingLabel == "9 s left")
        controller.pauseDismissCountdown()
        now += 5
        controller.refreshUndoRemaining()
        #expect(controller.callNoticeModel?.remainingLabel == "9 s left")
        controller.resumeDismissCountdown()
        now += 2
        controller.refreshUndoRemaining()
        #expect(controller.callNoticeModel?.remainingLabel == "7 s left")
    }

    @Test("the post-stop undo never delays the stop and keeps the stop timestamp first")
    func undoNeverDelaysStopTimestampOrder() {
        let stopAt = Date(timeIntervalSince1970: 1_800_000_000)
        let shownAt = stopAt.addingTimeInterval(0.25)
        let notice = MeetingPostStopUndoNotice(stopAt: stopAt, shownAt: shownAt)
        #expect(notice.stopAt == stopAt)
        #expect(notice.timestampOrderIsStopFirst)
        #expect(notice.wasShownAfterStop)
        #expect(!notice.wasShownBeforeStop)
        #expect(notice.delayAfterStop == 0.25)
        #expect(notice.shownAt >= notice.stopAt)
    }

    private func unifiedCalendarEvent(
        id: String,
        startDate: Date,
        isAllDay: Bool = false,
        meetingURL: URL?
    ) -> UnifiedCalendarEvent {
        UnifiedCalendarEvent(
            id: id,
            title: id,
            startDate: startDate,
            endDate: startDate.addingTimeInterval(30 * 60),
            isAllDay: isAllDay,
            source: .eventKit,
            meetingURL: meetingURL
        )
    }
}
