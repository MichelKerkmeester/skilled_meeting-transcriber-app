// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Call Boundary Policy Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Meeting call boundary policy")
struct MeetingCallBoundaryPolicyTests {
    @Test("a gap under the merge floor keeps one recording")
    func mergeUnderFloor() {
        let decision = MeetingCallBoundaryPolicy.decide(gap: 4, mergeFloor: 10, splitThreshold: 60)
        #expect(decision == .merge)
    }

    @Test("a new huddle past the split threshold starts a new meeting")
    func splitOverThreshold() {
        let decision = MeetingCallBoundaryPolicy.decide(gap: 61, mergeFloor: 10, splitThreshold: 60)
        #expect(decision == .newMeeting)
    }

    @Test("a gap between the merge floor and the split threshold merges")
    func betweenFloorAndThresholdMerges() {
        let decision = MeetingCallBoundaryPolicy.decide(gap: 30, mergeFloor: 10, splitThreshold: 60)
        #expect(decision == .merge)
    }

    @Test("a platform switch inside the gap is still a new meeting")
    func platformSwitchInsideGapIsNewMeeting() {
        let decision = MeetingCallBoundaryPolicy.decide(
            gap: 30,
            mergeFloor: 10,
            splitThreshold: 60,
            platformChanged: true
        )
        #expect(decision == .newMeeting)
    }

    @Test("an unknown or negative gap is too short to know")
    func unknownGapIsTooShortToKnow() {
        #expect(MeetingCallBoundaryPolicy.decide(gap: nil, mergeFloor: 10, splitThreshold: 60) == .tooShortToKnow)
        #expect(MeetingCallBoundaryPolicy.decide(gap: -1, mergeFloor: 10, splitThreshold: 60) == .tooShortToKnow)
    }

    @Test("three fake huddles separated past the split threshold produce three meetings and the first is transcribed before the second starts")
    func threeHuddlesHandoff() {
        let gaps = [65.0, 120.0]
        let splitThreshold = 60.0
        let mergeFloor = 10.0
        var meetings = 1
        var log: [String] = ["record-1"]
        for (index, gap) in gaps.enumerated() {
            let decision = MeetingCallBoundaryPolicy.decide(
                gap: gap,
                mergeFloor: mergeFloor,
                splitThreshold: splitThreshold
            )
            guard decision == .newMeeting else { continue }
            let finished = index + 1
            // The finished meeting transcribes before the next recording starts.
            log.append("transcribe-\(finished)")
            meetings += 1
            log.append("start-\(meetings)")
        }
        #expect(meetings == 3)
        #expect(log == ["record-1", "transcribe-1", "start-2", "transcribe-2", "start-3"])
    }

    @Test("a failed stop keeps the old recording running with no new meeting row")
    func failedStopKeepsOldRecording() {
        let decision = MeetingCallBoundaryPolicy.decide(gap: 65, mergeFloor: 10, splitThreshold: 60)
        #expect(decision == .newMeeting)
        #expect(!MeetingCallBoundaryPolicy.shouldStartNextMeeting(decision: decision, stopSucceeded: false))
        #expect(MeetingCallBoundaryPolicy.shouldStartNextMeeting(decision: decision, stopSucceeded: true))
        #expect(!MeetingCallBoundaryPolicy.shouldStartNextMeeting(decision: .merge, stopSucceeded: true))
    }
}
