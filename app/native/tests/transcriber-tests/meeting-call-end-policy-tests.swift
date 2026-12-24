// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Call End Policy Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Meeting call end policy")
struct MeetingCallEndPolicyTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let grace: TimeInterval = 3

    private func makeSource(bundle: String?, url: String? = nil) -> MeetingAutoStopSource {
        MeetingCandidate(
            id: url ?? bundle ?? "device",
            platform: .unknown,
            appName: bundle ?? "Device",
            url: url,
            evidence: url == nil ? [.audioInputProcess] : [.browserURL, .audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: bundle
        ).asAutoStopSource()
    }

    private func released(
        input: MeetingEndSignals.Input = .released,
        assertion: MeetingEndSignals.Assertion = .unknown,
        camera: MeetingEndSignals.Camera = .unknown,
        room: MeetingEndSignals.Room = .unknown,
        tracked: Bool = true,
        sensorPositive: Bool = false,
        observedRunning: Bool = true,
        assertionHeld: Bool = false,
        cameraHeld: Bool = false,
        roomPresent: Bool = false,
        releasedAt: Date? = nil,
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
        signals.sensorMicPositive = sensorPositive
        signals.inputObservedRunning = observedRunning
        signals.assertionObservedHeld = assertionHeld
        signals.cameraObservedHeld = cameraHeld
        signals.roomObservedPresent = roomPresent
        signals.inputReleasedSince = releasedAt
        signals.assertionClearedSince = assertionClearedAt
        signals.cameraClearedSince = cameraClearedAt
        signals.roomGoneSince = roomGoneAt
        signals.assertionUnknownSince = assertionUnknownAt
        signals.cameraUnknownSince = cameraUnknownAt
        signals.roomUnknownSince = roomUnknownAt
        signals.observedAt = observedAt ?? now
        return signals
    }

    @Test("slack desktop ends on a tracked input release past the grace")
    func slackDesktop() {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .slackDesktop)
        #expect(rule.sourceClass == .reliable)
        #expect(rule.primarySignal == .inputRelease)
        // Slack has no assertion target, so no corroborating signal is named.
        #expect(rule.corroboratingSignal == nil)
        let signals = released(releasedAt: now.addingTimeInterval(-5))
        let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
        #expect(decision.reason?.source == .slackDesktop)
        #expect(decision.reason?.sourceClass == .reliable)
        #expect(decision.reason?.logLine.contains("input_release") == true)
        #expect(decision.reason?.logLine.contains("corroborated_by") == false)
    }

    @Test("slack in a browser ends when the tracked mic client releases")
    func slackBrowser() {
        let source = makeSource(bundle: "com.google.Chrome", url: "app.slack.com/huddle/T01/C01")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .slackBrowser)
        #expect(rule.sourceClass == .reliable)
        #expect(rule.corroboratingSignal == .roomGone)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                room: .gone,
                roomPresent: true,
                releasedAt: now.addingTimeInterval(-5),
                roomGoneAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .slackBrowser)
    }

    @Test("meet in a browser ends on a browser mic client release")
    func meetBrowser() {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .meetBrowser)
        #expect(rule.sourceClass == .reliable)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                room: .gone,
                roomPresent: true,
                releasedAt: now.addingTimeInterval(-5),
                roomGoneAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .meetBrowser)
    }

    @Test("zoom app ends on input release with the assertion as corroboration")
    func zoomApp() {
        let source = makeSource(bundle: "us.zoom.xos")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .zoomApp)
        #expect(rule.sourceClass == .reliable)
        #expect(rule.corroboratingSignal == .assertionClear)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                assertion: .cleared,
                assertionHeld: true,
                releasedAt: now.addingTimeInterval(-5),
                assertionClearedAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .zoomApp)
    }

    @Test("zoom web ends on the browser mic client release")
    func zoomWeb() {
        let source = makeSource(bundle: "com.google.Chrome", url: "zoom.us/j/123456789")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .zoomWeb)
        #expect(rule.sourceClass == .reliable)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                room: .gone,
                roomPresent: true,
                releasedAt: now.addingTimeInterval(-5),
                roomGoneAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .zoomWeb)
    }

    @Test("teams app ends on input release")
    func teamsApp() {
        let source = makeSource(bundle: "com.microsoft.teams2")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .teamsApp)
        #expect(rule.sourceClass == .reliable)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                assertion: .cleared,
                assertionHeld: true,
                releasedAt: now.addingTimeInterval(-5),
                assertionClearedAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .teamsApp)
    }

    @Test("teams web ends on the browser mic client release")
    func teamsWeb() {
        let source = makeSource(bundle: "com.google.Chrome", url: "teams.microsoft.com/l/meetup-join/123")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .teamsWeb)
        #expect(rule.sourceClass == .reliable)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                room: .gone,
                roomPresent: true,
                releasedAt: now.addingTimeInterval(-5),
                roomGoneAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .teamsWeb)
    }

    @Test("webex app ends on input release")
    func webexApp() {
        let source = makeSource(bundle: "com.webex.meetingmanager")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .webexApp)
        #expect(rule.sourceClass == .reliable)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                assertion: .cleared,
                assertionHeld: true,
                releasedAt: now.addingTimeInterval(-5),
                assertionClearedAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .webexApp)
    }

    @Test("webex web ends on the browser mic client release")
    func webexWeb() {
        let source = makeSource(bundle: "com.google.Chrome", url: "acme.webex.com/meet/room")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .webexWeb)
        #expect(rule.sourceClass == .reliable)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                room: .gone,
                roomPresent: true,
                releasedAt: now.addingTimeInterval(-5),
                roomGoneAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .webexWeb)
    }

    @Test("facetime ends on input release with camera clear as corroboration")
    func faceTime() {
        let source = makeSource(bundle: "com.apple.FaceTime")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.source == .faceTime)
        #expect(rule.sourceClass == .reliable)
        #expect(rule.corroboratingSignal == .cameraClear)
        let decision = MeetingCallEndPolicy.decide(
            signals: released(
                camera: .cleared,
                cameraHeld: true,
                releasedAt: now.addingTimeInterval(-5),
                cameraClearedAt: now.addingTimeInterval(-5)
            ),
            rule: rule,
            grace: grace,
            now: now
        )
        #expect(decision.reason?.source == .faceTime)
    }

    @Test("other audio device is unreliable and has no process end signal")
    func otherAudioDevice() {
        let source = makeSource(bundle: nil)
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: false)
        #expect(rule.source == .otherDevice)
        #expect(rule.sourceClass == .unreliable)
        #expect(rule.primarySignal == .silence)
        let decision = MeetingCallEndPolicy.decide(signals: .unavailable, rule: rule, grace: grace, now: now)
        #expect(decision == .unknown)
    }

    @Test("an unavailable signal source gives an unknown end and never an end")
    func unavailableSignalIsUnknown() {
        let rule = MeetingCallEndPolicy.defaultRule(for: .slackDesktop, trackedClientAvailable: true)
        #expect(MeetingCallEndPolicy.decide(signals: .unavailable, rule: rule, grace: grace, now: now) == .unknown)
        var signals = MeetingEndSignals()
        signals.observedAt = now
        signals.input = .unknown
        #expect(MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now) == .unknown)
    }

    @Test("an input release past the grace ends the call")
    func releasePastGraceEnds() {
        let rule = MeetingCallEndPolicy.defaultRule(for: .slackDesktop, trackedClientAvailable: true)
        let signals = released(releasedAt: now.addingTimeInterval(-4))
        #expect(MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now).reason != nil)
        #expect(MeetingCallEndPolicy.action(
            decision: MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now),
            rule: rule,
            autoStopEnabled: true
        ) == .stopNow)
    }

    @Test("an input release shorter than the grace does not end the call")
    func releaseShorterThanGraceDoesNotEnd() {
        let rule = MeetingCallEndPolicy.defaultRule(for: .slackDesktop, trackedClientAvailable: true)
        let signals = released(releasedAt: now.addingTimeInterval(-1))
        #expect(MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now) == .alive)
    }

    @Test("a live input read cancels a release and stays alive")
    func liveReadCancelsRelease() {
        let rule = MeetingCallEndPolicy.defaultRule(for: .slackDesktop, trackedClientAvailable: true)
        var signals = released(releasedAt: now.addingTimeInterval(-10))
        signals.input = .running
        signals.inputReleasedSince = nil
        #expect(MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now) == .alive)
    }

    @Test("a stale assertion cannot keep a released client alive")
    func staleAssertionCannotKeepReleasedClientAlive() {
        let rule = MeetingCallEndPolicy.defaultRule(for: .slackDesktop, trackedClientAvailable: true)
        let signals = released(
            assertion: .held,
            releasedAt: now.addingTimeInterval(-5)
        )
        let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
        #expect(decision.reason?.signal == .inputRelease)
    }

    @Test("a stale sensor attribution positive cannot keep a released client alive")
    func staleSensorPositiveLosesToRelease() {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        let signals = released(
            assertion: .held,
            sensorPositive: true,
            releasedAt: now.addingTimeInterval(-5)
        )
        let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
        let reason = decision.reason
        #expect(reason?.signal == .inputRelease)
        #expect(reason?.ignoredPositiveSignals.contains("sensor_attribution") == true)
        #expect(reason?.ignoredPositiveSignals.contains("assertion") == true)
        #expect(reason?.logLine.contains("assertion") == true)
        #expect(reason?.logLine.contains("sensor_attribution") == true)
    }

    @Test("a browser mic client release wins while a stale assertion and stale sensor line both read positive")
    func browserReleaseWinsOverStalePositives() {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        let signals = released(
            assertion: .held,
            room: .gone,
            sensorPositive: true,
            roomPresent: true,
            releasedAt: now.addingTimeInterval(-5),
            roomGoneAt: now.addingTimeInterval(-5)
        )
        let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
        let reason = decision.reason
        #expect(reason?.source == .meetBrowser)
        #expect(reason?.signal == .inputRelease)
        #expect(reason?.logLine.contains("input_release") == true)
        #expect(reason?.ignoredPositiveSignals.contains("assertion") == true)
        #expect(reason?.ignoredPositiveSignals.contains("sensor_attribution") == true)
    }

    @Test("a browser without a tracked mic client is unreliable and takes the countdown")
    func browserWithoutTrackedClientIsUnreliable() {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: false)
        #expect(rule.sourceClass == .unreliable)
        let signals = released(
            input: .unknown,
            assertion: .cleared,
            room: .gone,
            tracked: false,
            assertionHeld: true,
            roomPresent: true,
            assertionClearedAt: now.addingTimeInterval(-5),
            roomGoneAt: now.addingTimeInterval(-5)
        )
        let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
        #expect(decision.reason?.sourceClass == .unreliable)
        #expect(decision.reason?.signal == .assertionClear)
        #expect(decision.reason?.corroboratingSignal == .roomGone)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .countdown)
        #expect(MeetingCallEndPolicy.defaultRule(for: .faceTime, trackedClientAvailable: false).sourceClass == .corroborated)
    }

    @Test("an untracked browser with an unreadable room gives the notice, never a countdown")
    func untrackedBrowserUnreadableRoomDoesNotEnd() {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: false)
        let signals = released(
            input: .unknown,
            assertion: .cleared,
            room: .unknown,
            tracked: false,
            assertionHeld: true,
            assertionClearedAt: now.addingTimeInterval(-5)
        )
        let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
        guard case .likely(let reason) = decision else {
            Issue.record("expected a likely end notice, got \(decision)")
            return
        }
        #expect(reason.signal == .assertionClear)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .warnOnly)
    }

    @Test("an assertion clear alone on an untracked app gives the notice and never counts down")
    func untrackedAppAssertionClearAloneGivesNotice() {
        for source in [MeetingCallEndSource.zoomApp, .teamsApp, .webexApp] {
            let rule = MeetingCallEndPolicy.defaultRule(for: source, trackedClientAvailable: false)
            let signals = released(
                input: .unknown,
                assertion: .cleared,
                tracked: false,
                assertionHeld: true,
                assertionClearedAt: now.addingTimeInterval(-5)
            )
            let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
            guard case .likely(let reason) = decision else {
                Issue.record("expected a likely end notice for \(source)")
                continue
            }
            #expect(reason.signal == .assertionClear)
            #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .warnOnly)
        }
    }

    @Test("an untracked browser with the room still present gives the notice, never a countdown")
    func untrackedBrowserRoomPresentDoesNotEnd() {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: false)
        let signals = released(
            input: .unknown,
            assertion: .cleared,
            room: .present,
            tracked: false,
            assertionHeld: true,
            roomPresent: true,
            assertionClearedAt: now.addingTimeInterval(-5)
        )
        let decision = MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now)
        guard case .likely(let reason) = decision else {
            Issue.record("expected a likely end notice, got \(decision)")
            return
        }
        #expect(reason.signal == .assertionClear)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .warnOnly)
    }

    @Test("a left browser call whose page keeps its address counts down once its connection closed")
    func closedConnectionEndsBrowserCall() {
        for source in [MeetingCallEndSource.meetBrowser, .slackBrowser, .zoomWeb, .teamsWeb, .webexWeb] {
            let rule = MeetingCallEndPolicy.defaultRule(for: source, trackedClientAvailable: true)
            for room in [MeetingEndSignals.Room.present, .unknown] {
                func decide(_ assertion: MeetingEndSignals.Assertion, clearedAgo: TimeInterval?) -> MeetingCallEndDecision {
                    MeetingCallEndPolicy.decide(
                        signals: released(
                            assertion: assertion,
                            room: room,
                            assertionHeld: true,
                            roomPresent: true,
                            releasedAt: now.addingTimeInterval(-20),
                            assertionClearedAt: clearedAgo.map { now.addingTimeInterval(-$0) },
                            roomUnknownAt: room == .unknown ? now.addingTimeInterval(-60) : nil
                        ),
                        rule: rule, grace: grace, now: now
                    )
                }
                // A mute lets go of the microphone and keeps the connection open.
                #expect(decide(.held, clearedAgo: nil) == .alive)
                #expect(decide(.cleared, clearedAgo: 1) == .alive)
                let closed = decide(.cleared, clearedAgo: 5)
                #expect(closed.reason?.signal == .inputRelease)
                #expect(closed.reason?.corroboratingSignal == .assertionClear)
                #expect(MeetingCallEndPolicy.action(decision: closed, rule: rule, autoStopEnabled: true) == .countdown)
                #expect(MeetingCallEndPolicy.action(decision: closed, rule: rule, autoStopEnabled: false) == .warnOnly)
            }
        }
    }

    @Test("a tracked browser input release is held back while the room is still present")
    func trackedBrowserRoomPresentHoldsRelease() {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.sourceClass == .reliable)
        let present = released(
            assertion: .held,
            room: .present,
            roomPresent: true,
            releasedAt: now.addingTimeInterval(-5)
        )
        #expect(MeetingCallEndPolicy.decide(signals: present, rule: rule, grace: grace, now: now) == .alive)

        let gone = released(
            room: .gone,
            roomPresent: true,
            releasedAt: now.addingTimeInterval(-5),
            roomGoneAt: now.addingTimeInterval(-5)
        )
        let decision = MeetingCallEndPolicy.decide(signals: gone, rule: rule, grace: grace, now: now)
        #expect(decision.reason?.signal == .inputRelease)
        #expect(decision.reason?.corroboratingSignal == .roomGone)
        #expect(decision.reason?.logLine.contains("corroborated_by=room_gone") == true)

        let unreadable = released(releasedAt: now.addingTimeInterval(-5))
        let held = MeetingCallEndPolicy.decide(signals: unreadable, rule: rule, grace: grace, now: now)
        #expect(held == .unknown)
        #expect(MeetingCallEndPolicy.action(decision: held, rule: rule, autoStopEnabled: true) == .none)

        let longUnreadable = released(
            releasedAt: now.addingTimeInterval(-5),
            roomUnknownAt: now.addingTimeInterval(-5)
        )
        let notice = MeetingCallEndPolicy.decide(signals: longUnreadable, rule: rule, grace: grace, now: now)
        guard case .likely(let reason) = notice else {
            Issue.record("expected a likely end notice, got \(notice)")
            return
        }
        #expect(reason.signal == .inputRelease)
        #expect(reason.corroboratingSignal == nil)
        #expect(reason.logLine.contains("corroborated_by") == false)
        #expect(MeetingCallEndPolicy.action(decision: notice, rule: rule, autoStopEnabled: true) == .warnOnly)
    }

    @Test("a reliable app rule checks its corroboration when it can be read")
    func reliableAppRuleChecksCorroboration() {
        let source = makeSource(bundle: "us.zoom.xos")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        let stillHeld = released(
            assertion: .held,
            assertionHeld: true,
            releasedAt: now.addingTimeInterval(-5)
        )
        #expect(MeetingCallEndPolicy.decide(signals: stillHeld, rule: rule, grace: grace, now: now) == .alive)

        let cleared = released(
            assertion: .cleared,
            assertionHeld: true,
            releasedAt: now.addingTimeInterval(-5),
            assertionClearedAt: now.addingTimeInterval(-5)
        )
        let confirmed = MeetingCallEndPolicy.decide(signals: cleared, rule: rule, grace: grace, now: now)
        #expect(confirmed.reason?.corroboratingSignal == .assertionClear)
        #expect(confirmed.reason?.logLine.contains("corroborated_by=assertion_clear") == true)

        let pending = released(
            assertion: .cleared,
            assertionHeld: true,
            releasedAt: now.addingTimeInterval(-5),
            assertionClearedAt: now.addingTimeInterval(-1)
        )
        let held = MeetingCallEndPolicy.decide(signals: pending, rule: rule, grace: grace, now: now)
        #expect(held == .alive)
        #expect(MeetingCallEndPolicy.action(decision: held, rule: rule, autoStopEnabled: true) == .none)

        let unreadable = released(
            assertion: .unknown,
            releasedAt: now.addingTimeInterval(-5),
            assertionUnknownAt: now.addingTimeInterval(-1)
        )
        let waiting = MeetingCallEndPolicy.decide(signals: unreadable, rule: rule, grace: grace, now: now)
        #expect(waiting == .unknown)
        #expect(MeetingCallEndPolicy.action(decision: waiting, rule: rule, autoStopEnabled: true) == .none)

        let longUnreadable = released(
            assertion: .unknown,
            releasedAt: now.addingTimeInterval(-5),
            assertionUnknownAt: now.addingTimeInterval(-5)
        )
        let notice = MeetingCallEndPolicy.decide(signals: longUnreadable, rule: rule, grace: grace, now: now)
        guard case .likely(let reason) = notice else {
            Issue.record("expected a likely end notice, got \(notice)")
            return
        }
        #expect(reason.signal == .inputRelease)
        #expect(reason.corroboratingSignal == nil)
        #expect(reason.logLine.contains("corroborated_by") == false)
        #expect(MeetingCallEndPolicy.action(decision: notice, rule: rule, autoStopEnabled: true) == .warnOnly)
    }

    @Test("one tracked recheck and zero full enumerations run while recording")
    func trackedRecheckWithoutFullEnumeration() async {
        let slack = makeSource(bundle: "com.tinyspeck.slackmacgap")
        let policy = MeetingSignalRefreshPolicy()
        let decision = policy.decision(
            trigger: .fallbackTimer,
            state: MeetingSignalRefreshState(),
            monitoringMode: .sourceLiveness(sessionID: 7, source: slack),
            audioEvidence: MeetingAudioAttributionEvidence(
                deviceMicActive: true,
                selfAudioActivityActive: false,
                externalMicBundleIDs: ["com.tinyspeck.slackmacgap"]
            ),
            now: now
        )
        #expect(decision.refreshTrackedAudioProcesses)
        #expect(!decision.refreshAudioAttribution)

        final class Counter {
            var rechecks = 0
            var fullEnumerations = 0
        }
        let counter = Counter()
        let tracked = AudioProcessActivity(
            audioObjectID: 41,
            pid: 42,
            bundleID: "com.tinyspeck.slackmacgap",
            appName: "Slack",
            isRunningInput: false,
            isRunningOutput: true,
            deviceIDs: []
        )
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in
                counter.rechecks += 1
                return processes
            },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil }
        )
        let signals = await reader.read(
            source: slack,
            trackedProcesses: [tracked],
            sensorSnapshot: .empty,
            now: now
        )
        #expect(signals.input == .released)
        #expect(counter.rechecks == 1)
        #expect(counter.fullEnumerations == 0)
        #expect(await reader.trackedRecheckCount == 1)
        #expect(await reader.fullEnumerationCount == 0)
    }

    @Test("a closed browser tab never ends a call on its own while the browser keeps the mic")
    func closedBrowserTabOnlyCorroborates() async {
        let normalized = MeetingURLNormalizer.normalize("https://meet.google.com/aaa-bbbb-ccc")!
        final class ProviderState {
            var closed = false
        }
        let state = ProviderState()
        let app = RunningAppSnapshot(bundleID: "com.google.Chrome", appName: "Chrome", processIdentifier: 99, isActive: true)
        let collector = BrowserMeetingActivityCollector(
            roomTabsProbeProvider: { _ in
                state.closed ? ["https://example.com"] : [normalized.url]
            }
        )
        let source = makeSource(bundle: "com.google.Chrome", url: normalized.url)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { $0 },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in
                collector.openRoomPresence(
                    normalizedURL: normalized.url,
                    browserBundleID: "com.google.Chrome",
                    runningApps: [app]
                )
            }
        )
        let process = AudioProcessActivity(
            audioObjectID: 9, pid: 99, bundleID: "com.google.Chrome", appName: "Chrome",
            isRunningInput: true, isRunningOutput: true, deviceIDs: []
        )
        let first = await reader.read(source: source, trackedProcesses: [process], sensorSnapshot: .empty, now: now)
        #expect(first.room == .present)
        state.closed = true
        let second = await reader.read(source: source, trackedProcesses: [process], sensorSnapshot: .empty, now: now.addingTimeInterval(2))
        #expect(second.roomGone)
        #expect(second.input == .running)

        // The rule the app builds for this source names the room as
        // corroboration only, so the gone room ends nothing past the grace.
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: second.trackedClientAvailable)
        #expect(rule.primarySignal == .inputRelease)
        #expect(rule.corroboratingSignal == .roomGone)
        let decision = MeetingCallEndPolicy.decide(
            signals: second,
            rule: rule,
            grace: grace,
            now: now.addingTimeInterval(60)
        )
        #expect(decision == .alive)
    }

    @Test("camera clear alone gives the notice and clears nothing on a held camera")
    func corroboratedNeedsConfirmation() {
        let rule = MeetingCallEndPolicy.defaultRule(for: .faceTime, trackedClientAvailable: false)
        #expect(rule.sourceClass == .corroborated)
        let cleared = released(
            input: .unknown,
            camera: .cleared,
            tracked: false,
            cameraHeld: true,
            cameraClearedAt: now.addingTimeInterval(-5)
        )
        let likely = MeetingCallEndPolicy.decide(signals: cleared, rule: rule, grace: grace, now: now)
        #expect(likely.reason != nil)
        #expect(MeetingCallEndPolicy.action(decision: likely, rule: rule, autoStopEnabled: true) == .warnOnly)
        let held = released(
            input: .unknown,
            camera: .held,
            tracked: false,
            cameraHeld: true
        )
        #expect(MeetingCallEndPolicy.decide(signals: held, rule: rule, grace: grace, now: now) == .alive)
    }

    @Test("an assertion clear is not an alternative end while the tracked input runs")
    func assertionClearIsNotAnAlternativeEnd() {
        let source = makeSource(bundle: "us.zoom.xos")
        let rule = MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: true)
        #expect(rule.corroboratingSignal == .assertionClear)
        let signals = released(
            input: .running,
            assertion: .cleared,
            tracked: true,
            observedRunning: true,
            assertionHeld: true,
            assertionClearedAt: now.addingTimeInterval(-5)
        )
        #expect(MeetingCallEndPolicy.decide(signals: signals, rule: rule, grace: grace, now: now) == .alive)
    }

    // MARK: UNDO AFTER THE STOP
    // Guards the lost rest of a call: Undo once required a completed meeting, while the first result
    // takes 21 to 104 seconds and the notice lives 15, so the click did nothing at all.
    @Test("Undo while the stopped meeting is still processing starts a new recording")
    func undoWhileProcessingRecordsAgain() {
        #expect(!MeetingResumePolicy.canResume(status: .processing))
        #expect(MeetingCallEndUndoPolicy.action(
            isStopping: false, isRecordingOrStarting: false, canResume: false, limitReached: false) == .startFollowUp)
    }

    @Test("Undo reopens a finished meeting and never stops a recording that already runs")
    func undoResumesOrKeeps() {
        #expect(MeetingCallEndUndoPolicy.action(
            isStopping: false, isRecordingOrStarting: false, canResume: true, limitReached: false) == .resume)
        for canResume in [true, false] {
            #expect(MeetingCallEndUndoPolicy.action(
                isStopping: false, isRecordingOrStarting: true, canResume: canResume, limitReached: true) == .keepCurrentRecording)
        }
    }

    @Test("Undo waits for the capture to close and says so when it never does")
    func undoWaitsForCapture() {
        #expect(MeetingCallEndUndoPolicy.action(
            isStopping: true, isRecordingOrStarting: true, canResume: false, limitReached: false) == .wait)
        #expect(MeetingCallEndUndoPolicy.action(
            isStopping: true, isRecordingOrStarting: true, canResume: false, limitReached: true) == .fail)
        #expect(MeetingCallEndUndoPolicy.action(
            isStopping: false, isRecordingOrStarting: false, canResume: false, limitReached: true) == .startFollowUp)
    }
}

private extension MeetingCandidate {
    func asAutoStopSource() -> MeetingAutoStopSource {
        MeetingAutoStopSource(candidate: self)
    }
}
