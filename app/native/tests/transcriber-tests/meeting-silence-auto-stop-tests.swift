// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Silence Auto Stop Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Meeting silence auto stop")
struct MeetingSilenceAutoStopTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("both streams quiet past the threshold schedule one stop")
    func bothStreamsQuietPastThresholdStops() {
        var tracker = MeetingSilenceAutoStopTracker(threshold: 300)
        let first = tracker.tick(
            now: start,
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        // The first quiet tick only starts the clock.
        #expect(first == .none)
        var after = tracker
        let due = after.tick(
            now: start.addingTimeInterval(300),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(due == .scheduleStop)
        let again = after.tick(
            now: start.addingTimeInterval(400),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(again == .none)
    }

    @Test("one stream quiet does not stop the recording")
    func oneStreamQuietDoesNotStop() {
        var tracker = MeetingSilenceAutoStopTracker(threshold: 300)
        _ = tracker.tick(now: start, micQuiet: true, systemQuiet: false, isPaused: false, sourceClass: .unreliable)
        let decision = tracker.tick(
            now: start.addingTimeInterval(600),
            micQuiet: true,
            systemQuiet: false,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(decision == .none)
        #expect(tracker.bothQuietSince == nil)
    }

    @Test("paused does not stop and resume inside the threshold resets it")
    func pausedAndResumeResetThreshold() {
        var tracker = MeetingSilenceAutoStopTracker(threshold: 300)
        _ = tracker.tick(now: start, micQuiet: true, systemQuiet: true, isPaused: true, sourceClass: .unreliable)
        let pausedDecision = tracker.tick(
            now: start.addingTimeInterval(600),
            micQuiet: true,
            systemQuiet: true,
            isPaused: true,
            sourceClass: .unreliable
        )
        #expect(pausedDecision == .none)
        #expect(tracker.bothQuietSince == nil)
        _ = tracker.tick(now: start, micQuiet: true, systemQuiet: true, isPaused: false, sourceClass: .unreliable)
        tracker.noteResume(now: start.addingTimeInterval(200))
        #expect(tracker.bothQuietSince == nil)
        let resumedDecision = tracker.tick(
            now: start.addingTimeInterval(250),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(resumedDecision == .none)
    }

    @Test("keep recording cancels the pending stop and starts a fresh silence run")
    func keepRecordingCancelsStop() {
        var tracker = MeetingSilenceAutoStopTracker(threshold: 300)
        _ = tracker.tick(now: start, micQuiet: true, systemQuiet: true, isPaused: false, sourceClass: .unreliable)
        let due = tracker.tick(
            now: start.addingTimeInterval(300),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(due == .scheduleStop)
        tracker.keepRecording(now: start.addingTimeInterval(301), countdown: 10)
        #expect(!tracker.isStopScheduled)
        #expect(tracker.bothQuietSince == nil)
        let afterKeep = tracker.tick(
            now: start.addingTimeInterval(310),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(afterKeep == .none)
        let afterExtension = tracker.tick(
            now: start.addingTimeInterval(311),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(afterExtension == .none)
        let freshRun = tracker.tick(
            now: start.addingTimeInterval(610),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(freshRun == .scheduleStop)

        // Sound returns and a later quiet run reports once again.
        tracker.keepRecording(now: start.addingTimeInterval(611), countdown: 10)
        _ = tracker.tick(
            now: start.addingTimeInterval(612),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        _ = tracker.tick(
            now: start.addingTimeInterval(620),
            micQuiet: false,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        _ = tracker.tick(
            now: start.addingTimeInterval(630),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        let freshQuiet = tracker.tick(
            now: start.addingTimeInterval(930),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .unreliable
        )
        #expect(freshQuiet == .scheduleStop)
    }

    @Test("a changed setting judges the standing quiet run again at once")
    func rejudgeRepeatsStandingQuietRun() {
        var tracker = MeetingSilenceAutoStopTracker()
        func tick(_ offset: TimeInterval) -> MeetingSilenceNetDecision {
            tracker.tick(now: start.addingTimeInterval(offset), micQuiet: true, systemQuiet: true,
                         isPaused: false, sourceClass: .unreliable)
        }
        #expect(tick(0) == .none)
        #expect(tick(600) == .scheduleStop)
        #expect(tick(603) == .none)
        tracker.rejudge()
        #expect(tick(606) == .scheduleStop)
    }

    @Test("the silence net applies only to unreliable sources and defaults to ten minutes")
    func unreliableOnlyAndRange() {
        var reliable = MeetingSilenceAutoStopTracker()
        #expect(reliable.threshold == 600)
        _ = reliable.tick(now: start, micQuiet: true, systemQuiet: true, isPaused: false, sourceClass: .reliable)
        let decision = reliable.tick(
            now: start.addingTimeInterval(2000),
            micQuiet: true,
            systemQuiet: true,
            isPaused: false,
            sourceClass: .reliable
        )
        #expect(decision == .none)
        var clipped = MeetingSilenceAutoStopTracker(threshold: 1)
        #expect(clipped.threshold == 300)
        clipped.configure(threshold: 99999)
        #expect(clipped.threshold == 1800)
    }
}
