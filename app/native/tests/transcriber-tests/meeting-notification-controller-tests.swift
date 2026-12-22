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

    @Test("Single-action prompts use available text width")
    @MainActor
    func singleActionPromptsUseAvailableTextWidth() {
        let subtitle = "Still transcribing. Stop if the meeting ended." as NSString
        let subtitleWidth = subtitle.size(withAttributes: [.font: AppFonts.regular(11)]).width
        let cardWidth = MeetingNotificationController.singleActionCardWidth(
            requiredTextWidth: subtitleWidth,
            textX: 14
        )
        let textWidth = MeetingNotificationController.singleActionTextWidth(cardWidth: cardWidth, textX: 14)

        #expect(cardWidth > 344)
        #expect(textWidth >= subtitleWidth)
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

    @Test("Every join action label fits the split button")
    @MainActor
    func everyJoinActionLabelFitsSplitButton() {
        for action in MeetingJoinDefaultAction.allCases {
            #expect(
                MeetingNotificationController.splitButtonLabelFits(action.buttonLabel),
                "\(action.buttonLabel) overflows the \(MeetingNotificationController.splitButtonWidth)pt split button"
            )
        }
        for label in ["Stop & Transcribe", "Stop, Join, Record"] {
            #expect(MeetingNotificationController.splitButtonLabelFits(label), "\(label) overflows the split button")
        }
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
        controller.appState.upcomingCalendarEvents = [late, insidePromptWindow]

        controller.markLateAutoRecordEventsHandled(now: now)

        let lateKey = "\(late.id)|\(Int(late.startDate.timeIntervalSince1970))"
        let insideKey = "\(insidePromptWindow.id)|\(Int(insidePromptWindow.startDate.timeIntervalSince1970))"
        #expect(controller.autoRecordedCalendarEventIDs.contains(lateKey))
        #expect(!controller.autoRecordedCalendarEventIDs.contains(insideKey))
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
        let rescheduled = unifiedCalendarEvent(id: "meeting", startDate: startDate.addingTimeInterval(60), meetingURL: meetingURL)

        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [joinable],
            eventID: "meeting",
            startDate: startDate,
            hiddenEventIDs: []
        ) == joinable)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [hidden],
            eventID: "meeting",
            startDate: startDate,
            hiddenEventIDs: ["meeting"]
        ) == nil)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [noLink],
            eventID: "meeting",
            startDate: startDate,
            hiddenEventIDs: []
        ) == nil)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [allDay],
            eventID: "meeting",
            startDate: startDate,
            hiddenEventIDs: []
        ) == nil)
        #expect(ScheduledMeetingNotificationPolicy.startingNowCandidate(
            from: [rescheduled],
            eventID: "meeting",
            startDate: startDate,
            hiddenEventIDs: []
        ) == nil)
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

    @Test("the two-action notice stays within the single-action width and stacks its buttons")
    @MainActor
    func twoActionNoticeStaysWithinSingleActionWidth() {
        let width = MeetingNotificationController.twoActionCardWidth(
            requiredTextWidth: 260,
            textX: 49,
            primaryLabel: "Keep recording",
            secondaryLabel: "Stop now"
        )
        #expect(width >= 344)
        #expect(width <= 420)
        let wide = MeetingNotificationController.twoActionCardWidth(
            requiredTextWidth: 700,
            textX: 49,
            primaryLabel: "Keep recording",
            secondaryLabel: "Stop now"
        )
        #expect(wide == 420)
        let buttonWidth = MeetingNotificationController.twoActionButtonWidth(
            primaryLabel: "Keep recording",
            secondaryLabel: "Stop now"
        )
        #expect(buttonWidth >= 84)
        #expect(2 * buttonWidth + TranscriberTheme.spacing8 <= 420 - 2 * TranscriberTheme.spacing12)
        #expect(MeetingNotificationController.twoActionCardHeight > 60)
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
