// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Mode Switch Clock Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

/// A meeting on synthetic devices that switches between the call and the room.
@Suite("Mode switches on the recorded clock", .serialized)
struct MeetingModeSwitchClockTests {
    private final class Rig {
        let producer = ContractProducer(useQueue: false, wrapped: false)
        let system = ContractSystemAudio()
        let session: MeetingSession
        let resumed = DispatchSemaphore(value: 0)
        private let cut = OSAllocatedUnfairLock(initialState: [(source: String, timing: MeetingChunkTimingSnapshot)]())
        /// The time of the test. The session reads it too, so a second passes without waiting for one.
        private let clock: OSAllocatedUnfairLock<Int64>

        init(mode: MeetingCaptureMode) {
            let clock = OSAllocatedUnfairLock(initialState: MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time()))
            self.clock = clock
            let route = RouteAwareMeetingMicRecorder(systemDefaultRecorder:
                StreamingMeetingMicRecorderAdapter(recorder: producer, kind: .systemDefaultStreaming))
            session = MeetingSession(title: "mode switch", calendarEventID: nil, backend: .parakeetEnglish,
                runtime: RuntimePaths(repoRoot: URL(fileURLWithPath: NSTemporaryDirectory()),
                                      menuIcon: nil, appIcon: nil, bundlePath: nil),
                config: AppConfig(), templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
                transcriptionCoordinator: TranscriptionCoordinator(), meetingMicRecorder: route,
                systemAudioCapture: system, captureMode: mode,
                aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor()), microphoneClock: { clock.withLock { $0 } })
            session.testingConsumeChunk = { [cut] source, _, timing in cut.withLock { $0.append((source, timing)) } }
            producer.afterResume = { [resumed] in resumed.signal() }
        }

        /// The chunks of the call audio that hold samples.
        var systemChunks: [MeetingChunkTimingSnapshot] { chunks("system") }
        var microphoneChunks: [MeetingChunkTimingSnapshot] { chunks("mic") }

        private func chunks(_ source: String) -> [MeetingChunkTimingSnapshot] {
            session.testingPipelineBarrier()
            return cut.withLock { $0.filter { $0.source == source && $0.timing.sampleCount > 0 }.map(\.timing) }
        }

        /// How much the call recorder has in its own file: its samples, the gaps it filled itself and
        /// the silence the session asked for.
        var systemFileFrames: Int {
            session.testingPipelineBarrier()
            return system.fileFrames
        }

        /// Time passes without a microphone.
        func microphoneIsAway(_ frames: Int) { clock.withLock { $0 += Int64(frames) } }

        func callIsAway(_ frames: Int) {
            system.fileFrames += frames
            system.onCaptureGap?(frames)
            session.testingPipelineBarrier()
        }

        func microphone(_ count: Int) throws {
            var left = count
            // A native tap never hands over more than one buffer at a time.
            while left > 0 {
                let block = min(left, 8000)
                let start = clock.withLock { now in defer { now += Int64(block) }; return now }
                try producer.emit([Int](repeating: 1, count: block), at: start)
                producer.drainAcceptedAudio()
                left -= block
            }
            session.testingPipelineBarrier()
        }

        func call(_ count: Int) {
            system.fileFrames += count
            var left = count
            while left > 0 {
                let block = min(left, 1600)
                system.onPCMSamples?([Int16](repeating: 9, count: block))
                left -= block
            }
            session.testingPipelineBarrier()
        }

        func pauseAndResume() async throws {
            await MainActor.run { session.pause(); session.resume() }
            let done = try await MeetingCaptureLifecycle.onDriverQueue { [resumed] in resumed.wait(timeout: .now() + 5) }
            try #require(done == .success)
        }
    }

    @Test("a meeting that starts in person puts later call audio where it was heard")
    func startsInPerson() async throws {
        let rig = Rig(mode: .inPerson)
        try await rig.session.testingStartCapture()
        try rig.microphone(3200)
        #expect(await rig.session.setCaptureMode(.call))
        rig.call(160)
        try rig.microphone(160)
        // The switch away cuts the chunk of the call.
        #expect(await rig.session.setCaptureMode(.inPerson))
        #expect(rig.systemChunks == [.init(startSampleIndex: 3200, sampleCount: 160)])
        #expect(rig.session.captureModeTrace.storedSegments == [
            .init(mode: .inPerson, start: 0, end: 0.2), .init(mode: .call, start: 0.2, end: 0.21),
        ])

        // The kept recording holds the call audio at the same place.
        let urls = await rig.session.testingFinishCapture()
        defer { for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) } }
        let recording = try #require(urls.2)
        let samples = try Data(contentsOf: recording).dropFirst(WavWriter.headerSize)
            .withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        #expect(samples.count == 3360 * 2)
        #expect(samples.firstIndex(of: 9) == 3200 * 2 + 1)
    }

    @Test("a pause never counts in the place of a switch", arguments: ["during the call", "in person"])
    func pauseAndSwitch(place: String) async throws {
        let rig = Rig(mode: .call)
        try await rig.session.testingStartCapture()
        rig.call(1600)
        try rig.microphone(1600)
        if place == "during the call" { try await rig.pauseAndResume() }
        #expect(await rig.session.setCaptureMode(.inPerson))
        try rig.microphone(1600)
        if place == "in person" { try await rig.pauseAndResume() }
        #expect(await rig.session.setCaptureMode(.call))
        rig.call(320)
        try rig.microphone(320)
        #expect(await rig.session.setCaptureMode(.inPerson))
        #expect(rig.systemChunks == [
            .init(startSampleIndex: 0, sampleCount: 1600), .init(startSampleIndex: 3200, sampleCount: 320),
        ])
        #expect(rig.session.captureModeTrace.storedSegments == [
            .init(mode: .call, start: 0, end: 0.1), .init(mode: .inPerson, start: 0.1, end: 0.2),
            .init(mode: .call, start: 0.2, end: 0.22),
        ])
        rig.session.discard()
        await rig.session.testingWaitForDiscard()
    }

    // Fails when the place of a pause comes from the wall, or when the switch before it is not on the
    // same clock: the first line after the pause then keeps the time from before it.
    @Test("a pause after a mode switch keeps its place and its length, and the next line reads the clock")
    func pauseAfterSwitch() async throws {
        let rig = Rig(mode: .call)
        let wall = OSAllocatedUnfairLock(initialState: Date(timeIntervalSince1970: 1_800_000_000))
        rig.session.wallClock = { wall.withLock { $0 } }
        let stored = OSAllocatedUnfairLock(initialState: [MeetingPausedSession]())
        rig.session.onPauseRecorded = { session in stored.withLock { $0.append(session) } }
        rig.producer.beforePause = { wall.withLock { $0 += 1200 } }
        try await rig.session.testingStartCapture()
        rig.call(1600)
        try rig.microphone(1600)
        #expect(await rig.session.setCaptureMode(.inPerson))
        try rig.microphone(1600)
        // Twenty minutes pass between the press on Pause and Resume.
        try await rig.pauseAndResume()
        #expect(rig.session.pauses == [.init(at: 0.2, seconds: 1200)])
        #expect(await rig.session.setCaptureMode(.call))
        rig.call(320)
        try rig.microphone(320)
        try await rig.pauseAndResume()
        #expect(rig.session.pauses == [.init(at: 0.2, seconds: 1200), .init(at: 0.22, seconds: 1200)])
        #expect(rig.systemChunks.last == .init(startSampleIndex: 3200, sampleCount: 320))

        let start = try #require(rig.session.startTime)
        #expect(stored.withLock { $0.map(\.pauses.count) } == [1, 2])
        #expect(stored.withLock { $0.allSatisfy { $0.start == start && $0.end == nil } })
        // The call audio after the switch back begins right where the pause ended.
        let clock = [0.1, 0.2].map { rig.session.pauses.clockDate(recorded: $0, from: start).timeIntervalSince(start) }
        #expect(abs(clock[0] - 0.1) < 0.001 && abs(clock[1] - 1200.2) < 0.001)
        rig.session.discard()
        await rig.session.testingWaitForDiscard()
    }

    /// The blocks do not divide by the four samples of an echo canceller frame, so a rest waits in it
    /// when the gap begins. Above five seconds the recording has silence before the gap is known.
    @Test("audio after a gap stands that much later on every track", arguments: ["microphone", "call"], [80_000, 112_000, 320_000])
    func gapInOneSource(source: String, gap: Int) async throws {
        let rig = Rig(mode: .call)
        let block = 1601
        try await rig.session.testingStartCapture()
        rig.call(block)
        try rig.microphone(block)
        if source == "microphone" {
            rig.call(gap)
            rig.microphoneIsAway(gap)
        } else {
            try rig.microphone(gap)
            rig.callIsAway(gap)
        }
        rig.call(block)
        try rig.microphone(block)
        // A pause cuts both chunks and is no gap itself.
        try await rig.pauseAndResume()
        let broken = source == "microphone" ? rig.microphoneChunks : rig.systemChunks
        #expect(broken == [
            .init(startSampleIndex: 0, sampleCount: Int64(block)),
            .init(startSampleIndex: Int64(block + gap), sampleCount: Int64(block)),
        ])
        let whole = source == "microphone" ? rig.systemChunks : rig.microphoneChunks
        #expect(whole == [.init(startSampleIndex: 0, sampleCount: Int64(2 * block + gap))])

        let urls = await rig.session.testingFinishCapture()
        defer { for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) } }
        let recording = try #require(urls.2)
        let samples = try Data(contentsOf: recording).dropFirst(WavWriter.headerSize)
            .withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        try #require(samples.count == (2 * block + gap) * 2)
        let sides = (0...1).map { channel in stride(from: channel, to: samples.count, by: 2).map { samples[$0] } }
        let away = sides[source == "microphone" ? 0 : 1], present = sides[source == "microphone" ? 1 : 0]
        // The rest the echo canceller held comes out when the microphone is back, inside the gap.
        #expect(away[block..<(block + gap)].filter { $0 != 0 }.count < 4)
        #expect(away[(block + gap)...].allSatisfy { $0 != 0 })
        #expect(present.allSatisfy { $0 != 0 })
    }

    @Test("a source that is away when the meeting pauses goes on at the right time", arguments: ["call", "microphone"])
    func gapThatEndsInAPause(source: String) async throws {
        let rig = Rig(mode: .call)
        try await rig.session.testingStartCapture()
        rig.call(1600)
        try rig.microphone(1600)
        let gap = 48_000
        if source == "call" {
            // No block ends this gap, so the recorder never reports it.
            try rig.microphone(gap)
        } else {
            rig.call(gap)
            rig.microphoneIsAway(gap)
        }
        try await rig.pauseAndResume()
        rig.call(1600)
        try rig.microphone(1600)
        try await rig.pauseAndResume()
        let away = source == "call" ? rig.systemChunks : rig.microphoneChunks
        #expect(away == [
            .init(startSampleIndex: 0, sampleCount: 1600),
            .init(startSampleIndex: Int64(1600 + gap), sampleCount: 1600),
        ])
        #expect(rig.systemFileFrames == 3200 + gap)

        let urls = await rig.session.testingFinishCapture()
        defer { for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) } }
        let recording = try #require(urls.2)
        let samples = try Data(contentsOf: recording).dropFirst(WavWriter.headerSize)
            .withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        try #require(samples.count == (3200 + gap) * 2)
        #expect(samples[((1600 + gap) * 2)...].allSatisfy { $0 != 0 })
    }

    // Fails when the session adds what is missing on its own clock: the recorder filled the gap in its
    // file already, but its report came after the press on Pause and was dropped.
    @Test("call audio that returns between Pause and the pause of its recorder counts its gap once")
    func gapThatEndsAsThePauseBegins() async throws {
        let rig = Rig(mode: .call)
        try await rig.session.testingStartCapture()
        rig.call(1600)
        try rig.microphone(1600)
        let gap = 48_000
        try rig.microphone(gap)
        // The phase is paused here and the pause boundary has not run.
        rig.producer.beforePause = { [unowned rig] in rig.callIsAway(gap) }
        try await rig.pauseAndResume()
        rig.producer.beforePause = nil
        #expect(rig.systemFileFrames == 1600 + gap)
        rig.call(1600)
        try rig.microphone(1600)
        try await rig.pauseAndResume()
        #expect(rig.systemFileFrames == 3200 + gap)
        #expect(rig.systemChunks == [
            .init(startSampleIndex: 0, sampleCount: 1600),
            .init(startSampleIndex: Int64(1600 + gap), sampleCount: 1600),
        ])
        rig.session.discard()
        await rig.session.testingWaitForDiscard()
    }

    // Fails when the first block after the start or after Resume always counts as on time.
    @Test("a microphone that comes back after the start or after Resume goes on at the right time",
          arguments: ["start", "resume"], [48_000, 320_000])
    func microphoneReturnsLate(after: String, gap: Int) async throws {
        let rig = Rig(mode: .call)
        try await rig.session.testingStartCapture()
        let before = after == "resume" ? 1600 : 0
        if before > 0 {
            rig.call(before)
            try rig.microphone(before)
            try await rig.pauseAndResume()
        }
        rig.call(gap)
        rig.microphoneIsAway(gap)
        rig.call(1600)
        try rig.microphone(1600)
        try await rig.pauseAndResume()
        #expect(rig.microphoneChunks.last == .init(startSampleIndex: Int64(before + gap), sampleCount: 1600))
        #expect(rig.systemChunks.last == .init(startSampleIndex: Int64(before), sampleCount: Int64(gap + 1600)))

        let urls = await rig.session.testingFinishCapture()
        defer { for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) } }
        let recording = try #require(urls.2)
        let samples = try Data(contentsOf: recording).dropFirst(WavWriter.headerSize)
            .withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        try #require(samples.count == (before + gap + 1600) * 2)
        let microphone = stride(from: 0, to: samples.count, by: 2).map { samples[$0] }
        #expect(microphone[before..<(before + gap)].allSatisfy { $0 == 0 })
        #expect(microphone[(before + gap)...].allSatisfy { $0 != 0 })
    }

    // Fails when the microphone is due only once both sources run: its first line then stands at 0.
    @Test("a microphone that starts after the call audio keeps the time it needed")
    func microphoneStartsLater() async throws {
        let rig = Rig(mode: .call)
        rig.producer.beforeStart = { [unowned rig] in
            for _ in 0..<5 {
                rig.microphoneIsAway(1600)
                rig.call(1600)
            }
        }
        try await rig.session.testingStartCapture()
        rig.call(1600)
        try rig.microphone(1600)
        try await rig.pauseAndResume()
        #expect(rig.microphoneChunks == [.init(startSampleIndex: 8000, sampleCount: 1600)])
        #expect(rig.systemChunks == [.init(startSampleIndex: 0, sampleCount: 9600)])

        let urls = await rig.session.testingFinishCapture()
        defer { for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) } }
        let recording = try #require(urls.2)
        let samples = try Data(contentsOf: recording).dropFirst(WavWriter.headerSize)
            .withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        try #require(samples.count == 9600 * 2)
        let microphone = stride(from: 0, to: samples.count, by: 2).map { samples[$0] }
        #expect(microphone[..<8000].allSatisfy { $0 == 0 })
        #expect(microphone[8000...].allSatisfy { $0 != 0 })
    }

    @Test("call audio that is away at a switch to In person keeps its file as long as the call", arguments: [false, true])
    func gapThatEndsInPerson(quietSinceTheSwitch: Bool) async throws {
        let rig = Rig(mode: quietSinceTheSwitch ? .inPerson : .call)
        try await rig.session.testingStartCapture()
        if quietSinceTheSwitch {
            // The whole first stretch of the call passes before anybody speaks.
            try rig.microphone(1600)
            #expect(await rig.session.setCaptureMode(.call))
        } else {
            rig.call(1600)
            try rig.microphone(1600)
        }
        try rig.microphone(48_000)
        #expect(await rig.session.setCaptureMode(.inPerson))
        try rig.microphone(1600)
        #expect(await rig.session.setCaptureMode(.call))
        rig.call(320)
        try rig.microphone(320)
        #expect(await rig.session.setCaptureMode(.inPerson))

        #expect(rig.systemChunks.last == .init(startSampleIndex: 51_200, sampleCount: 320))
        let trace = rig.session.captureModeTrace
        let callFrames = trace.storedSegments.filter { $0.mode == .call }.map { ($0.duration * 16_000).rounded() }.reduce(0, +)
        // What a tap missed before its first sound goes in front of its file at Stop.
        let missed = Int((rig.session.testingSystemTrackLeadIn * 16_000).rounded())
        #expect(missed == (quietSinceTheSwitch ? 48_000 : 0))
        let finishedFrames = rig.systemFileFrames + missed
        #expect(finishedFrames == Int(callFrames))
        // The first word after the return maps to the time it was said.
        #expect(abs(trace.meetingTime(forSystemTrack: Double(finishedFrames - 320) / 16_000 + 0.001) - 3.201) < 0.0001)
        rig.session.discard()
        await rig.session.testingWaitForDiscard()
    }

    // Fails when a switch takes its place from a clock that stood still with the microphone, and when
    // silence the recording already holds is added again after the switch.
    @Test("a switch while the microphone is away counts the time it missed", arguments: [MeetingCaptureMode.inPerson, .call])
    func switchWithoutMicrophone(startsAs mode: MeetingCaptureMode) async throws {
        let rig = Rig(mode: mode)
        try await rig.session.testingStartCapture()
        if mode == .call { rig.call(1600) }
        try rig.microphone(1600)
        var position = 1600
        if mode == .call {
            // Above five seconds the recording writes silence for the microphone by itself.
            rig.call(112_000)
            rig.microphoneIsAway(112_000)
            position += 112_000
            #expect(await rig.session.setCaptureMode(.inPerson))
        }
        rig.microphoneIsAway(48_000)
        position += 48_000
        #expect(await rig.session.setCaptureMode(.call))
        rig.call(8000)
        rig.microphoneIsAway(8000)
        rig.call(320)
        try rig.microphone(320)
        try await rig.pauseAndResume()

        #expect(rig.systemChunks.last == .init(startSampleIndex: Int64(position), sampleCount: 8320))
        #expect(rig.microphoneChunks.last == .init(startSampleIndex: Int64(position + 8000), sampleCount: 320))
        #expect(await rig.session.setCaptureMode(.inPerson))
        let call = try #require(rig.session.captureModeTrace.storedSegments.last { $0.mode == .call })
        #expect(call.start == Double(position) / 16_000 && call.end == Double(position + 8320) / 16_000)

        let urls = await rig.session.testingFinishCapture()
        defer { for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) } }
        let recording = try #require(urls.2)
        let samples = try Data(contentsOf: recording).dropFirst(WavWriter.headerSize)
            .withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        try #require(samples.count == (position + 8320) * 2)
        let sides = (0...1).map { channel in stride(from: channel, to: samples.count, by: 2).map { samples[$0] } }
        #expect(sides[0][..<1600].allSatisfy { $0 != 0 } && sides[0][(position + 8000)...].allSatisfy { $0 != 0 })
        #expect(sides[0].filter { $0 != 0 }.count == 1920)
        #expect(sides[1][position...].allSatisfy { $0 != 0 })
        #expect(sides[1][(position - 48_000)..<position].allSatisfy { $0 == 0 })
    }

    @Test("only missing time counts as a gap")
    func gapDetection() {
        var gap = MeetingCaptureGap()
        #expect(gap.frames(before: 100, count: 10) == 0)
        // Clock jitter, then a block without a time, then an overlap of two devices.
        #expect(gap.frames(before: 110 + MeetingCaptureGap.smallest - 1, count: 10) == 0)
        #expect(gap.frames(before: nil, count: 10) == 0)
        #expect(gap.frames(before: 50, count: 10) == 0)
        let end = 110 + MeetingCaptureGap.smallest - 1 + 20
        #expect(gap.frames(before: end + 80_000, count: 10) == 80_000)
        gap.restart()
        #expect(gap.frames(before: 9_000_000, count: 10) == 0)
        // A tap that is due but quiet until somebody speaks.
        gap.restart(at: 0)
        #expect(gap.frames(before: 160_000, count: 10) == 160_000)
        // The start is announced after a block already came. That block still counts.
        gap.begin(at: 100_000)
        #expect(gap.frames(before: 160_010, count: 10) == 0)
        gap.restart()
        gap.begin(at: 0)
        #expect(gap.frames(before: 8_000, count: 10) == 8_000)
        // An open gap counts up to now, and only the rest of it when the source returns.
        #expect(gap.close(at: 8_010 + MeetingCaptureGap.smallestOpen - 1) == 0)
        #expect(gap.close(at: 48_010) == 40_000)
        #expect(gap.frames(before: 58_010, count: 10) == 10_000)
        gap.restart()
        #expect(gap.close(at: 900_000) == 0)
        // Both sources run now, and the other one came first. Its moment stays.
        gap.beginIfNew(at: 0)
        gap.beginIfNew(at: 8_000)
        #expect(gap.frames(before: 8_000, count: 10) == 8_000)
    }

    @Test("a chunk clock only moves forward, and never while its file holds audio")
    func advance() {
        var clock = MeetingChunkTimingTracker()
        clock.advance(to: 10)
        #expect(clock.endSampleIndex == nil)
        clock.start()
        clock.advance(to: 10)
        clock.advance(to: 4)
        #expect(clock.endSampleIndex == 10)
        clock.append(sampleCount: 5)
        clock.advance(to: 100)
        #expect(clock.finish() == .init(startSampleIndex: 10, sampleCount: 5))
    }
}
