// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Microphone Arrival Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

/// A microphone that stops by itself in an in-person meeting, where no call audio gives it away.
@Suite("Meeting microphone arrival")
struct MeetingMicrophoneArrivalTests {
    /// A session on two fake microphones: the automatic one and the one a handoff takes.
    private final class Room {
        let automatic = FakeMeetingMicRecorder(kind: .systemDefaultStreaming)
        let replacement = FakeMeetingMicRecorder(kind: .appScopedAudioQueue)
        let session: MeetingSession
        let states = OSAllocatedUnfairLock(initialState: [MeetingMicHealthState]())
        let outcomes = OSAllocatedUnfairLock(initialState: [MeetingMicHandoffOutcome]())
        private var clock = Date()

        init(mode: MeetingCaptureMode = .inPerson) {
            session = MeetingSession(
                title: "Made up", calendarEventID: nil, backend: .parakeetEnglish,
                runtime: RuntimePaths(repoRoot: FileManager.default.temporaryDirectory, menuIcon: nil, appIcon: nil, bundlePath: nil),
                config: AppConfig(), templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
                transcriptionCoordinator: TranscriptionCoordinator(),
                // The five seconds a handoff has are not under test, and a busy Mac can use them up.
                meetingMicRecorder: RouteAwareMeetingMicRecorder(
                    systemDefaultRecorder: automatic, appScopedRecorder: replacement, handoffTimeout: 600),
                systemAudioCapture: ContractSystemAudio(), captureMode: mode,
                aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor())
            )
            session.onMicHealthChanged = { [states] snapshot in states.withLock { $0.append(snapshot.state) } }
            session.onMicRouteHandoff = { [outcomes] outcome in outcomes.withLock { $0.append(outcome) } }
        }

        var warned: Bool { states.withLock { $0.contains(.micCallbacksMissing) } }

        func block(_ recorder: FakeMeetingMicRecorder, _ value: Int16) {
            recorder.emit([Int16](repeating: value, count: 160), admitted: true)
            session.testingPipelineBarrier()
        }

        /// Looks the way the once a second timer does, that many seconds long.
        func look(_ seconds: Int) {
            for _ in 0..<seconds {
                clock = max(clock, Date()).addingTimeInterval(1)
                session.testingCheckMicrophoneArrival(now: clock)
            }
        }

        /// The limit only guards against a hang. A busy Mac can hold the recorder's queues for many seconds.
        func waitUntil(_ condition: () -> Bool) async throws {
            for _ in 0..<6_000 { guard !condition() else { break }; try await Task.sleep(for: .milliseconds(10)) }
            #expect(condition())
        }

        func end() async {
            session.discard()
            await session.testingWaitForDiscard()
        }
    }

    @Test("A stopped automatic microphone is reported and replaced")
    func stoppedMicrophoneIsReplaced() async throws {
        let room = Room()
        try await room.session.testingStartCapture()
        room.block(room.automatic, 900)
        room.look(3)
        #expect(!room.warned)
        #expect(room.replacement.startCalls == 0)
        room.look(1)
        #expect(room.warned)
        try await room.waitUntil { room.replacement.startCalls == 1 }
        room.block(room.replacement, 900)
        try await room.waitUntil { room.outcomes.withLock { $0 } == [.promoted] }
        room.block(room.replacement, 900)
        #expect(room.states.withLock { $0.last } == .healthy)
        await room.end()
    }

    @Test("A silent room, a pause and a slow first block raise nothing")
    func quietIsNoAlarm() async throws {
        let room = Room()
        try await room.session.testingStartCapture()
        room.look(5)
        for _ in 0..<20 {
            room.block(room.automatic, 0)
            room.look(1)
        }
        room.session.pause()
        room.look(30)
        room.session.resume()
        try await room.waitUntil { room.automatic.resumeCalls == 1 }
        room.look(5)
        room.block(room.automatic, 0)
        room.look(2)
        #expect(!room.warned)
        #expect(room.replacement.startCalls == 0)
        await room.end()
    }

    @Test("With call audio the look leaves the microphone to the other checks, and a switch to the room starts it")
    func modeSwitchStartsTheCheck() async throws {
        let room = Room(mode: .call)
        try await room.session.testingStartCapture()
        room.block(room.automatic, 900)
        room.look(20)
        #expect(!room.warned)
        #expect(await room.session.setCaptureMode(.inPerson))
        room.look(1)
        room.block(room.automatic, 900)
        room.look(4)
        #expect(room.warned)
        await room.end()
    }

    @Test("The timer finds the stop by itself within a few seconds")
    func timerFindsTheStop() async throws {
        let room = Room()
        try await room.session.testingStartCapture()
        room.session.testingWatchMicrophoneArrival()
        room.block(room.automatic, 900)
        try await room.waitUntil { room.warned }
        await room.end()
    }
}
