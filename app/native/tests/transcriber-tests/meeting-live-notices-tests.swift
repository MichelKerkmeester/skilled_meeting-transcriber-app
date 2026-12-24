// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Live Notices Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

/// The start state, the recording bar, the microphone warning and the system audio note share one
/// place on the live page. These tests hold their order and what they may say together.
@MainActor
@Suite("Live meeting notices", .serialized)
struct MeetingLiveNoticesTests {
    private static let refused = MeetingStartCopy.systemAudioNote(.init(systemAudio: .unavailable), isPaused: false)!

    private func frame(_ node: RenderedAccessibilityNode) -> CGRect? {
        (node.node.value(forKey: "accessibilityFrame") as? NSValue)?.rectValue
    }

    @Test("both notices stand below Stop, the microphone first, and do not contradict each other")
    func bothNoticesKeepStopFree() async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        fixture.appState.meetingCaptureStatus = MeetingCaptureStatus(systemAudio: .unavailable)
        fixture.warn()
        let probe = fixture.probe(width: 1100, height: 600)
        defer { probe.close() }
        await probe.settle(12)

        let stop = try #require(probe.nodes.first { $0.role == "AXButton" && $0.text.contains(TranscriberRecordingBarLogic.stopTitle) }
            .flatMap(frame))
        let microphone = try #require(probe.node(containing: AudioWarningFixture.silent).flatMap(frame))
        let system = try #require(probe.node(containing: Self.refused.title).flatMap(frame))
        // Screen coordinates grow upwards, so below means a smaller y.
        #expect(microphone.maxY <= stop.minY)
        #expect(system.maxY <= microphone.minY)
        #expect(probe.window.frame.insetBy(dx: -1, dy: -1).contains(stop))
        #expect(probe.count(of: "Your microphone is recording.") == 0)
    }

    @Test("a starting page has no Stop, no Live and no microphone warning")
    func startingClaimsNothing() async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        fixture.appState.isMeetingRecording = false
        fixture.appState.isMeetingStarting = true
        fixture.warn()
        let probe = fixture.probe()
        defer { probe.close() }
        await probe.settle(12)
        #expect(probe.count(of: MeetingStartCopy.startingTitle) >= 1)
        #expect(probe.count(of: AudioWarningFixture.silent) == 0)
        #expect(probe.count(of: "Following live") == 0)
        #expect(!probe.nodes.contains { $0.role == "AXButton" && $0.text.contains(TranscriberRecordingBarLogic.stopTitle) })
    }

    @Test("the system audio note leaves the microphone out while that is not heard")
    func noteWithoutMicrophone() {
        for state in [MeetingSystemAudioState.starting, .silent, .unavailable] {
            let note = MeetingStartCopy.systemAudioNote(.init(systemAudio: state), isPaused: false, microphoneIsHeard: false)
            #expect(note?.message.contains("microphone") == false)
            #expect(note?.message.isEmpty == false)
        }
    }

    @Test("the Today band shows no live card while the meeting only starts")
    func todayWaitsForSound() {
        let meetings = [ListFixture.meeting(1, "Standup", start: ListFixture.date(hour: 9), status: .recording)]
        func overview(isStarting: Bool) -> TodayOverview {
            TodayOverviewLogic.overview(meetings: meetings, upcoming: [], now: ListFixture.now,
                                        calendar: ListFixture.calendar, isStarting: isStarting)
        }
        #expect(overview(isStarting: false).liveCount == 1)
        #expect(overview(isStarting: true).liveCount == 0)
        #expect(overview(isStarting: true).cards.isEmpty)
    }
}
