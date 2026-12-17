// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Signal Probe Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Meeting signal probe")
struct MeetingSignalProbeTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("the sample carries every signal group and no meeting title, room URL text or file path")
    func sampleCarriesGroupsAndNoPrivateContent() throws {
        let probe = MeetingSignalProbe(
            readAssertionNames: { _ in ["WebRTC has active PeerConnections"] },
            readMicClients: {
                [MeetingSignalMicClient(
                    pid: 42,
                    bundleID: "com.google.Chrome",
                    isRunningInput: true,
                    isRunningOutput: true,
                    deviceCount: 1
                )]
            },
            readCameraBundleIDs: { ["com.google.Chrome"] },
            readRoomState: { _ in "match" },
            readDefaultOutputRunning: { true }
        )
        let sample = probe.sample(bundle: "com.google.Chrome", now: now)
        let data = try JSONEncoder().encode(sample)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains("assertions"))
        #expect(json.contains("micClients"))
        #expect(json.contains("cameraBundleIDs"))
        #expect(json.contains("room"))
        #expect(json.contains("defaultOutputRunning"))
        #expect(!json.contains("meet.google.com"))
        #expect(!json.contains("/Users/"))
        #expect(!json.contains("quarterly planning"))
        #expect(sample.micClients.first?.isRunningOutput == true)
        #expect(sample.micClients.first?.deviceCount == 1)
        #expect(sample.room == "match")
        #expect(sample.defaultOutputRunning == true)
    }

    @Test("the call signal log line appears once per two seconds with a fake ticker")
    func callSignalLineCadence() {
        var state = MeetingCallSignalLogState()
        let first = state.lineIfDue(now: now, isRecording: true, micActive: true, systemActive: true)
        #expect(first == "call_signal mic=active system=active")
        #expect(state.lineIfDue(now: now.addingTimeInterval(1), isRecording: true, micActive: true, systemActive: true) == nil)
        let second = state.lineIfDue(now: now.addingTimeInterval(2), isRecording: true, micActive: false, systemActive: false)
        #expect(second == "call_signal mic=silent system=silent")
        #expect(state.lineIfDue(now: now.addingTimeInterval(3), isRecording: true, micActive: false, systemActive: false) == nil)
        #expect(state.lineIfDue(now: now.addingTimeInterval(4), isRecording: false, micActive: false, systemActive: false) == nil)
        let resumed = state.lineIfDue(now: now.addingTimeInterval(4.5), isRecording: true, micActive: true, systemActive: false)
        #expect(resumed == "call_signal mic=active system=silent")
    }
}
