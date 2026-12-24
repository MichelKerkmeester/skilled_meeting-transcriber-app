// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Call End Replay Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// Replays the two call shapes of 2026-12-23 with invented call and room ids:
/// a Slack desktop call whose tracked input releases, and a browser call with
/// no tracked client whose assertion and room state decide the end.
@Suite("Meeting call end replay")
struct MeetingCallEndReplayTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let grace: TimeInterval = 3

    private func slackSource() -> MeetingAutoStopSource {
        MeetingAutoStopSource(candidate: MeetingCandidate(
            id: "fixture-slack-call",
            platform: .slack,
            appName: "Slack",
            url: nil,
            evidence: [.audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: "com.tinyspeck.slackmacgap"
        ))
    }

    private func browserSource() -> MeetingAutoStopSource {
        MeetingAutoStopSource(candidate: MeetingCandidate(
            id: "fixture-meet-call",
            platform: .googleMeet,
            appName: "Fixture Browser",
            url: "meet.google.com/aaa-bbbb-ccc",
            evidence: [.browserURL, .audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: "com.google.Chrome"
        ))
    }

    private func signals(
        input: MeetingEndSignals.Input = .unknown,
        assertion: MeetingEndSignals.Assertion = .unknown,
        camera: MeetingEndSignals.Camera = .unknown,
        room: MeetingEndSignals.Room = .unknown,
        tracked: Bool = false,
        inputObservedRunning: Bool = false,
        assertionObservedHeld: Bool = false,
        cameraObservedHeld: Bool = false,
        roomObservedPresent: Bool = false,
        inputReleasedAt: Date? = nil,
        assertionClearedAt: Date? = nil,
        cameraClearedAt: Date? = nil,
        roomGoneAt: Date? = nil,
        assertionUnknownAt: Date? = nil,
        cameraUnknownAt: Date? = nil,
        roomUnknownAt: Date? = nil,
        observedAt: Date? = nil
    ) -> MeetingEndSignals {
        var signals = MeetingEndSignals()
        signals.input = input
        signals.assertion = assertion
        signals.camera = camera
        signals.room = room
        signals.trackedClientAvailable = tracked
        signals.inputObservedRunning = inputObservedRunning
        signals.assertionObservedHeld = assertionObservedHeld
        signals.cameraObservedHeld = cameraObservedHeld
        signals.roomObservedPresent = roomObservedPresent
        signals.inputReleasedSince = inputReleasedAt
        signals.assertionClearedSince = assertionClearedAt
        signals.cameraClearedSince = cameraClearedAt
        signals.roomGoneSince = roomGoneAt
        signals.assertionUnknownSince = assertionUnknownAt
        signals.cameraUnknownSince = cameraUnknownAt
        signals.roomUnknownSince = roomUnknownAt
        signals.observedAt = observedAt ?? now
        return signals
    }

    // MARK: SLACK REPLAY

    @Test("Slack replay ends once at the first report")
    func slackReplayEndsOnceAtFirstReport() {
        let source = slackSource()
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.sourceClass == .reliable)
        #expect(rule.corroboratingSignal == nil)

        var state = MeetingCallEndReportState()
        var endedPolls = 0
        var reports = 0
        var firstReason: MeetingEndReason?
        for offset in stride(from: 0.0, through: 30.0, by: 3.0) {
            let current = now.addingTimeInterval(offset)
            let decision = MeetingCallEndPolicy.decide(
                signals: signals(
                    input: .released,
                    tracked: true,
                    inputObservedRunning: true,
                    inputReleasedAt: now,
                    observedAt: current
                ),
                rule: rule,
                grace: grace,
                now: current
            )
            if case .ended(let reason) = decision {
                endedPolls += 1
                if state.observe(decision) == .newEnd {
                    reports += 1
                    if firstReason == nil { firstReason = reason }
                }
            } else {
                _ = state.observe(decision)
            }
        }
        #expect(endedPolls > 1)
        #expect(reports == 1)
        #expect(firstReason?.signal == .inputRelease)
        #expect(firstReason?.logLine.contains("corroborated_by") == false)
        #expect(MeetingCallEndPolicy.action(
            decision: .ended(firstReason ?? MeetingEndReason(
                source: .slackDesktop, sourceClass: .reliable, signal: .inputRelease,
                corroboratingSignal: nil, ignoredPositiveSignals: []
            )),
            rule: rule,
            autoStopEnabled: true
        ) == .stopNow)
    }

    // MARK: MEET REPLAY

    @Test("Meet replay: the two reports at 11:46 stop nothing")
    func meetReplayAt1146StopsNothing() {
        let rule = MeetingCallEndPolicy.rule(for: browserSource(), trackedClientAvailable: false)
        #expect(rule.sourceClass == .unreliable)
        #expect(rule.primarySignal == .assertionClear)
        #expect(rule.corroboratingSignal == .roomGone)

        let live = MeetingCallEndPolicy.decide(
            signals: signals(
                assertion: .held,
                room: .present,
                assertionObservedHeld: true,
                roomObservedPresent: true,
                observedAt: now
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(live == .alive)

        let clearedAt = now.addingTimeInterval(10)
        var state = MeetingCallEndReportState()
        var reports = 0
        for offset in [13.0, 16.0, 19.0] {
            let current = now.addingTimeInterval(offset)
            let decision = MeetingCallEndPolicy.decide(
                signals: signals(
                    assertion: .cleared,
                    room: .present,
                    assertionObservedHeld: true,
                    roomObservedPresent: true,
                    assertionClearedAt: clearedAt,
                    observedAt: current
                ),
                rule: rule,
                grace: grace,
                now: current
            )
            if case .ended = decision {
                reports += 1
                _ = state.observe(decision)
            } else {
                _ = state.observe(decision)
            }
        }
        #expect(reports == 0)
    }

    @Test("Meet stretch from 11:53 with the room still present gives the quiet notice")
    func meetReplayRoomStillPresentGivesNotice() {
        let rule = MeetingCallEndPolicy.rule(for: browserSource(), trackedClientAvailable: false)
        let clearedAt = now.addingTimeInterval(10)
        let decision = MeetingCallEndPolicy.decide(
            signals: signals(
                assertion: .cleared,
                room: .present,
                assertionObservedHeld: true,
                roomObservedPresent: true,
                assertionClearedAt: clearedAt,
                observedAt: now.addingTimeInterval(14)
            ),
            rule: rule,
            grace: grace,
            now: now.addingTimeInterval(14)
        )
        guard case .likely(let reason) = decision else {
            Issue.record("expected a likely end, got \(decision)")
            return
        }
        #expect(reason.signal == .assertionClear)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .warnOnly)
    }

    @Test("Meet stretch from 11:53 with the room gone gives one end and one countdown")
    func meetReplayRoomGoneGivesOneEnd() {
        let rule = MeetingCallEndPolicy.rule(for: browserSource(), trackedClientAvailable: false)
        let clearedAt = now.addingTimeInterval(10)
        let goneAt = now.addingTimeInterval(11)
        var state = MeetingCallEndReportState()
        var reports = 0
        var actions: [MeetingAutoStopAction] = []
        for offset in [15.0, 18.0, 21.0] {
            let current = now.addingTimeInterval(offset)
            let decision = MeetingCallEndPolicy.decide(
                signals: signals(
                    assertion: .cleared,
                    room: .gone,
                    assertionObservedHeld: true,
                    roomObservedPresent: true,
                    assertionClearedAt: clearedAt,
                    roomGoneAt: goneAt,
                    observedAt: current
                ),
                rule: rule,
                grace: grace,
                now: current
            )
            guard case .ended(let reason) = decision else { continue }
            #expect(reason.source == .meetBrowser)
            #expect(reason.sourceClass == .unreliable)
            #expect(reason.signal == .assertionClear)
            #expect(reason.corroboratingSignal == .roomGone)
            #expect(reason.logLine.contains("corroborated_by=room_gone"))
            if state.observe(decision) == .newEnd {
                reports += 1
                actions.append(MeetingCallEndPolicy.action(
                    decision: decision, rule: rule, autoStopEnabled: true
                ))
            }
        }
        #expect(reports == 1)
        #expect(actions == [.countdown])
    }

    @Test("Meet replay with an unreadable room gives the notice from the assertion alone")
    func meetReplayUnreadableRoomGivesNoEnd() {
        let rule = MeetingCallEndPolicy.rule(for: browserSource(), trackedClientAvailable: false)
        let decision = MeetingCallEndPolicy.decide(
            signals: signals(
                assertion: .cleared,
                room: .unknown,
                assertionObservedHeld: true,
                assertionClearedAt: now.addingTimeInterval(10),
                observedAt: now.addingTimeInterval(14)
            ),
            rule: rule,
            grace: grace,
            now: now.addingTimeInterval(14)
        )
        #expect(decision.reason?.signal == .assertionClear)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .warnOnly)
    }

    @Test("client tracked uses the reliable browser rule, untracked uses the corroborated one")
    func clientTrackedAndUntrackedRules() {
        let source = browserSource()
        let trackedRule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        let untrackedRule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: false)
        #expect(trackedRule.sourceClass == .reliable)
        #expect(trackedRule.primarySignal == .inputRelease)
        #expect(trackedRule.corroboratingSignal == .roomGone)
        #expect(untrackedRule.sourceClass == .unreliable)
        #expect(untrackedRule.primarySignal == .assertionClear)
        #expect(untrackedRule.corroboratingSignal == .roomGone)

        let releasedWhileRoomPresent = signals(
            input: .released,
            room: .present,
            tracked: true,
            inputObservedRunning: true,
            roomObservedPresent: true,
            inputReleasedAt: now.addingTimeInterval(-5),
            observedAt: now
        )
        #expect(MeetingCallEndPolicy.decide(
            signals: releasedWhileRoomPresent, rule: trackedRule, grace: grace, now: now
        ) == .alive)

        let releasedWithRoomGone = signals(
            input: .released,
            room: .gone,
            tracked: true,
            inputObservedRunning: true,
            roomObservedPresent: true,
            inputReleasedAt: now.addingTimeInterval(-5),
            roomGoneAt: now.addingTimeInterval(-5),
            observedAt: now
        )
        let trackedEnd = MeetingCallEndPolicy.decide(
            signals: releasedWithRoomGone, rule: trackedRule, grace: grace, now: now
        )
        #expect(trackedEnd.reason?.sourceClass == .reliable)
        #expect(trackedEnd.reason?.corroboratingSignal == .roomGone)

        let untrackedAssertionOnly = signals(
            assertion: .cleared,
            room: .present,
            assertionObservedHeld: true,
            roomObservedPresent: true,
            assertionClearedAt: now.addingTimeInterval(-5),
            observedAt: now
        )
        let untrackedNotice = MeetingCallEndPolicy.decide(
            signals: untrackedAssertionOnly, rule: untrackedRule, grace: grace, now: now
        )
        #expect(MeetingCallEndPolicy.action(decision: untrackedNotice, rule: untrackedRule, autoStopEnabled: true) == .warnOnly)

        let untrackedBoth = signals(
            assertion: .cleared,
            room: .gone,
            assertionObservedHeld: true,
            roomObservedPresent: true,
            assertionClearedAt: now.addingTimeInterval(-5),
            roomGoneAt: now.addingTimeInterval(-5),
            observedAt: now
        )
        let untrackedEnd = MeetingCallEndPolicy.decide(
            signals: untrackedBoth, rule: untrackedRule, grace: grace, now: now
        )
        #expect(untrackedEnd.reason?.sourceClass == .unreliable)
        #expect(untrackedEnd.reason?.signal == .assertionClear)
        #expect(untrackedEnd.reason?.corroboratingSignal == .roomGone)
    }

    // MARK: KEEP RECORDING AND ALIVE AGAIN

    @Test("Keep recording does not ask again for the same evidence until the call is seen alive")
    func keepRecordingDoesNotReaskForSameEvidence() {
        let rule = MeetingCallEndPolicy.rule(for: slackSource(), trackedClientAvailable: true)
        let first = MeetingCallEndPolicy.decide(
            signals: signals(
                input: .released,
                tracked: true,
                inputObservedRunning: true,
                inputReleasedAt: now.addingTimeInterval(-5),
                observedAt: now
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        let sameEvidence = MeetingCallEndPolicy.decide(
            signals: signals(
                input: .released,
                tracked: true,
                inputObservedRunning: true,
                inputReleasedAt: now.addingTimeInterval(-5),
                observedAt: now.addingTimeInterval(3)
            ),
            rule: rule,
            grace: grace,
            now: now.addingTimeInterval(3)
        )
        var state = MeetingCallEndReportState()
        #expect(state.observe(first) == .newEnd)
        // Keep recording cancels the countdown without resetting the report.
        #expect(state.observe(sameEvidence) == .repeatedEnd)
        let alive = MeetingCallEndPolicy.decide(
            signals: signals(input: .running, tracked: true, inputObservedRunning: true, observedAt: now.addingTimeInterval(6)),
            rule: rule,
            grace: grace,
            now: now.addingTimeInterval(6)
        )
        #expect(state.observe(alive) == .becameAlive)
        #expect(state.observe(first) == .newEnd)
    }

    @Test("after Keep recording a new kind of evidence reports once again")
    func keepRecordingReportsNewEvidenceKind() {
        let source = slackSource()
        let ended = MeetingCallEndDecision.ended(MeetingEndReason(
            source: .slackDesktop,
            sourceClass: .reliable,
            signal: .inputRelease,
            corroboratingSignal: nil,
            ignoredPositiveSignals: []
        ))
        let silenceReason = MeetingEndReason(
            source: .meetBrowser,
            sourceClass: .unreliable,
            signal: .silence,
            corroboratingSignal: nil,
            ignoredPositiveSignals: []
        )
        let silence = MeetingCallEndDecision.ended(silenceReason)
        var state = MeetingCallEndReportState()
        #expect(state.observe(ended) == .newEnd)
        state.noteKeepRecording()
        #expect(state.observe(ended) == .repeatedEnd)
        #expect(state.observe(silence) == .newEnd)
        #expect(state.observe(silence) == .repeatedEnd)
    }

    @Test("after Keep recording a fresh silence run reports once again")
    func keepRecordingReportsFreshSilenceRun() {
        let reason = MeetingEndReason(
            source: .meetBrowser,
            sourceClass: .unreliable,
            signal: .silence,
            corroboratingSignal: nil,
            ignoredPositiveSignals: []
        )
        var state = MeetingCallEndReportState()
        #expect(state.shouldReportEnd(reason) == true)
        #expect(state.shouldReportEnd(reason) == false)
        state.noteKeepRecording()
        #expect(state.shouldReportEnd(reason) == true)
        #expect(state.shouldReportEnd(reason) == false)
    }

    private func browserReason(
        _ signal: MeetingEndSignalKind, with second: MeetingEndSignalKind? = nil
    ) -> MeetingEndReason {
        MeetingEndReason(source: .meetBrowser, sourceClass: .unreliable, signal: signal,
                         corroboratingSignal: second, ignoredPositiveSignals: [])
    }

    @Test("evidence that alternates reports each kind once")
    func alternatingEvidenceReportsEachKindOnce() {
        let connection = MeetingCallEndDecision.likely(browserReason(.assertionClear))
        let room = MeetingCallEndDecision.likely(browserReason(.roomGone))
        var state = MeetingCallEndReportState()
        #expect(state.observe(connection) == .newEnd)
        #expect(state.observe(room) == .newEnd)
        #expect(state.observe(connection) == .repeatedEnd)
        #expect(state.observe(room) == .repeatedEnd)
        #expect(state.observe(.alive) == .becameAlive)
        #expect(state.observe(connection) == .newEnd)
    }

    @Test("a certain end that weakens is reported again so its countdown ends")
    func weakenedEndIsReported() {
        let likely = MeetingCallEndDecision.likely(browserReason(.assertionClear))
        let certain = MeetingCallEndDecision.ended(browserReason(.assertionClear, with: .roomGone))
        var state = MeetingCallEndReportState()
        #expect(state.observe(likely) == .newEnd)
        #expect(state.observe(certain) == .newEnd)
        #expect(state.observe(likely) == .newEnd)
        #expect(state.observe(likely) == .repeatedEnd)
        #expect(state.observe(certain) == .newEnd)
        // After Keep recording the same evidence stays quiet in either strength.
        state.noteKeepRecording()
        #expect(state.observe(certain) == .repeatedEnd)
        #expect(state.observe(likely) == .repeatedEnd)
    }

    @Test("a weaker sign withdraws every certain end, so each can count down again")
    func weakenedEndWithdrawsEveryCertainEnd() {
        let connection = MeetingCallEndDecision.ended(browserReason(.inputRelease, with: .assertionClear))
        let room = MeetingCallEndDecision.ended(browserReason(.inputRelease, with: .roomGone))
        let likely = MeetingCallEndDecision.likely(browserReason(.inputRelease))
        var state = MeetingCallEndReportState()
        #expect(state.observe(connection) == .newEnd)
        #expect(state.observe(room) == .newEnd)
        #expect(state.observe(likely) == .newEnd)
        #expect(state.observe(connection) == .newEnd)
        // What Keep recording answered stays quiet, also after a newer end came and went.
        state.noteKeepRecording()
        #expect(state.observe(room) == .newEnd)
        #expect(state.observe(likely) == .newEnd)
        #expect(state.observe(connection) == .repeatedEnd)
    }

    @Test("a browser call joined again muted counts as alive by its open connection")
    func openConnectionSeesBrowserCallAlive() {
        let rule = MeetingCallEndPolicy.rule(for: browserSource(), trackedClientAvailable: true)
        func seenAlive(_ assertion: MeetingEndSignals.Assertion) -> Bool {
            MeetingCallEndPolicy.callSeenAlive(
                signals: signals(input: .released, assertion: assertion, room: .unknown, tracked: true,
                                 inputObservedRunning: true, assertionObservedHeld: true, observedAt: now),
                rule: rule)
        }
        #expect(seenAlive(.held))
        #expect(!seenAlive(.cleared))
    }

    @Test("alive again during the countdown cancels the countdown and its notice")
    @MainActor
    func aliveAgainDuringCountdownCancelsNotice() {
        let rule = MeetingCallEndPolicy.rule(for: slackSource(), trackedClientAvailable: true)
        let ended = MeetingCallEndDecision.ended(MeetingEndReason(
            source: .slackDesktop,
            sourceClass: .reliable,
            signal: .inputRelease,
            corroboratingSignal: nil,
            ignoredPositiveSignals: []
        ))
        var state = MeetingCallEndReportState()
        #expect(state.observe(ended) == .newEnd)

        let notification = MeetingNotificationController()
        defer { notification.close() }
        #expect(notification.showEndCountdown(totalSeconds: 10, platform: .slack, onKeepRecording: {}, onStopNow: {}))
        #expect(notification.isVisible)
        #expect(notification.currentPromptID == MeetingNotificationController.endCountdownPromptID)

        let update = state.observe(.alive)
        #expect(update == .becameAlive)
        if update == .becameAlive {
            notification.closeEndCountdown()
        }
        #expect(!notification.isVisible)
        #expect(MeetingCallEndPolicy.action(decision: .alive, rule: rule, autoStopEnabled: true) == .none)
    }

    @Test("setting off shows one quiet advisory notice per end, with Stop recording")
    @MainActor
    func settingOffShowsOneNoticePerEnd() {
        let rule = MeetingCallEndPolicy.rule(for: slackSource(), trackedClientAvailable: true)
        let ended = MeetingCallEndDecision.ended(MeetingEndReason(
            source: .slackDesktop,
            sourceClass: .reliable,
            signal: .inputRelease,
            corroboratingSignal: nil,
            ignoredPositiveSignals: []
        ))
        #expect(MeetingCallEndPolicy.action(decision: ended, rule: rule, autoStopEnabled: false) == .warnOnly)
        var state = MeetingCallEndReportState()
        #expect(state.observe(ended) == .newEnd)
        #expect(state.observe(ended) == .repeatedEnd)

        let notification = MeetingNotificationController()
        defer { notification.close() }
        let shown = notification.show(
            promptID: MeetingNotificationController.callEndAdvisoryPromptID,
            title: TranscriberCallNoticeLogic.callEndedWhileRecordingTitle,
            subtitle: TranscriberCallNoticeLogic.callEndedWhileRecordingMessage,
            state: TranscriberCallNoticeLogic.recordingOnState,
            actionLabel: TranscriberCallNoticeLogic.stopRecordingLabel,
            platform: .slack,
            dismissAfter: TranscriberCallNoticeLogic.callEndedWhileRecordingDuration,
            onStartRecording: {},
            noticeKind: .advisory
        )
        #expect(shown)
        #expect(notification.callNoticeModel?.kind == .advisory)
        #expect(notification.callNoticeModel?.title == "The call seems to have ended")
        #expect(notification.callNoticeModel?.message == "Recording is still running.")
        #expect(notification.callNoticeModel?.primaryActionLabel == "Stop recording")
        #expect(notification.callNoticeModel?.showsClose == true)
    }
}
