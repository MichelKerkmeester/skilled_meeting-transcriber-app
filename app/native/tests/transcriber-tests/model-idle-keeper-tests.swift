// ───────────────────────────────────────────────────────────────
// MODULE: Model Idle Keeper Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import Foundation
import Testing
@testable import TranscriberApp

// What the idle release of the speech models must do. The keeper runs against an
// invented clock and an invented release, and the coordinator against the injected
// ASR factories, so no test loads a real model or waits in real time.

/// A wall clock that tests move by hand and any actor can read.
private final class InventedClock: @unchecked Sendable {
    private let lock = NSLock()
    private var now: Date

    init(_ now: Date) {
        self.now = now
    }

    func read() -> Date {
        lock.lock()
        defer { lock.unlock() }
        return now
    }

    func advance(by seconds: TimeInterval) {
        lock.lock()
        defer { lock.unlock() }
        now = now.addingTimeInterval(seconds)
    }
}

/// A counter the release closure can increment from its own task.
private final class LockedCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func increment() {
        lock.lock()
        defer { lock.unlock() }
        value += 1
    }

    func read() -> Int {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}

/// A flag a task can set and a test can read.
private final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false

    func set() {
        lock.lock()
        defer { lock.unlock() }
        value = true
    }

    func read() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}

/// The foreground answer the activity closure reads on the main actor.
@MainActor
private final class ForegroundAnswer {
    var busy = false
}

/// A gate a closure waits on, so a test can hold a release or an inference open.
private final class TestGate: @unchecked Sendable {
    private let lock = NSLock()
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var open = false

    func wait() async {
        await withCheckedContinuation { continuation in
            lock.lock()
            if open {
                lock.unlock()
                continuation.resume()
            } else {
                waiters.append(continuation)
                lock.unlock()
            }
        }
    }

    func openGate() {
        lock.lock()
        open = true
        let pending = waiters
        waiters.removeAll()
        lock.unlock()
        pending.forEach { $0.resume() }
    }
}

private struct InventedFailure: Error {}

@Suite("Model idle keeper", .serialized)
struct ModelIdleKeeperTests {
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    private func makeKeeper(clock: InventedClock, foreground: ForegroundAnswer, releases: LockedCounter,
                            release: @escaping @Sendable () async -> Void = {}) -> ModelIdleKeeper {
        ModelIdleKeeper(
            clock: clock.read,
            foregroundActivity: { foreground.busy },
            release: {
                releases.increment()
                await release()
            },
            idleInterval: 1_800,
            busyRetryInterval: 60,
            maximumBusyRetryInterval: 1_800
        )
    }

    @Test("releases after thirty minutes without a use")
    @MainActor
    func releasesAfterThirtyMinutes() async {
        let clock = InventedClock(start)
        let foreground = ForegroundAnswer()
        let releases = LockedCounter()
        let keeper = makeKeeper(clock: clock, foreground: foreground, releases: releases)
        await keeper.beginUse()
        await keeper.endUse()
        clock.advance(by: 1_800)
        await keeper.checkIdle()
        #expect(releases.read() == 1)
        #expect(await keeper.snapshot().releaseCount == 1)
        await keeper.cancelScheduledCheck()
    }

    @Test("no release at twenty nine minutes")
    @MainActor
    func noneAtTwentyNineMinutes() async {
        let clock = InventedClock(start)
        let foreground = ForegroundAnswer()
        let releases = LockedCounter()
        let keeper = makeKeeper(clock: clock, foreground: foreground, releases: releases)
        await keeper.beginUse()
        await keeper.endUse()
        clock.advance(by: 1_799)
        await keeper.checkIdle()
        #expect(releases.read() == 0)
        #expect(await keeper.snapshot().releaseCount == 0)
        await keeper.cancelScheduledCheck()
    }

    @Test("no release during a use, and the pause starts when the use ends")
    @MainActor
    func noneDuringUse() async {
        let clock = InventedClock(start)
        let foreground = ForegroundAnswer()
        let releases = LockedCounter()
        let keeper = makeKeeper(clock: clock, foreground: foreground, releases: releases)
        await keeper.beginUse()
        clock.advance(by: 3_600)
        await keeper.checkIdle()
        #expect(releases.read() == 0)
        #expect(await keeper.snapshot().activeUseCount == 1)
        await keeper.endUse()
        clock.advance(by: 1_799)
        await keeper.checkIdle()
        #expect(releases.read() == 0)
        clock.advance(by: 1)
        await keeper.checkIdle()
        #expect(releases.read() == 1)
        await keeper.cancelScheduledCheck()
    }

    @Test("a busy app at the end of the pause is asked again later, not every second")
    @MainActor
    func busyAppAsksAgainLater() async {
        let clock = InventedClock(start)
        let foreground = ForegroundAnswer()
        let releases = LockedCounter()
        let keeper = makeKeeper(clock: clock, foreground: foreground, releases: releases)
        await keeper.beginUse()
        await keeper.endUse()
        // A meeting or a dictation holds the foreground at the end of the pause.
        foreground.busy = true
        clock.advance(by: 1_800)
        await keeper.checkIdle()
        #expect(releases.read() == 0)
        // The next ask waits longer than the first retry of one minute.
        #expect(await keeper.snapshot().busyRetryDelay == 120)
        foreground.busy = false
        clock.advance(by: 120)
        await keeper.checkIdle()
        #expect(releases.read() == 1)
        await keeper.cancelScheduledCheck()
    }

    @Test("a use that starts during the release waits for it and loads again")
    @MainActor
    func useDuringReleaseWaits() async {
        let clock = InventedClock(start)
        let foreground = ForegroundAnswer()
        let releases = LockedCounter()
        let gate = TestGate()
        let keeper = makeKeeper(clock: clock, foreground: foreground, releases: releases, release: { await gate.wait() })
        await keeper.beginUse()
        await keeper.endUse()
        clock.advance(by: 1_800)
        await keeper.checkIdle()
        #expect(await keeper.snapshot().isReleasing)
        let began = LockedFlag()
        let waiting = Task {
            await keeper.beginUse()
            began.set()
        }
        // Give the waiting use every chance to run while the release is held open.
        for _ in 0..<20 { await Task.yield() }
        #expect(!began.read())
        #expect(await keeper.snapshot().activeUseCount == 0)
        gate.openGate()
        await waiting.value
        #expect(began.read())
        #expect(await keeper.snapshot().activeUseCount == 1)
        await keeper.endUse()
        await keeper.cancelScheduledCheck()
    }

    @Test("a sleeping Mac counts the pause by the wall clock")
    @MainActor
    func sleepingMacCountsWallClock() async {
        let clock = InventedClock(start)
        let foreground = ForegroundAnswer()
        let releases = LockedCounter()
        let keeper = makeKeeper(clock: clock, foreground: foreground, releases: releases)
        await keeper.beginUse()
        await keeper.endUse()
        // The Mac sleeps through the whole pause. Nothing runs while it sleeps, and
        // the first check after the wake sees the full pause on the wall clock.
        clock.advance(by: 4 * 3_600)
        await keeper.checkIdle()
        #expect(releases.read() == 1)
        await keeper.cancelScheduledCheck()
    }
}

@Suite("Transcription coordinator idle release", .serialized)
struct TranscriptionCoordinatorIdleTests {
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    /// One second of zeros, so nothing is ever heard.
    private static func silentWAV() throws -> URL {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("idle-keeper-\(UUID().uuidString).wav")
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = AVAudioFrameCount(16_000)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        try file.write(from: buffer)
        return url
    }

    @Test("releases after half an hour and the next dictation loads again with the same result")
    @MainActor
    func releaseAndReload() async throws {
        let clock = InventedClock(start)
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        let prepares = LockedCounter()
        await coordinator.testingInstallASR(prepare: { _ in prepares.increment() }, infer: { _, _ in
            .init(text: "invented text", segments: [])
        })
        let url = try Self.silentWAV()
        defer { try? FileManager.default.removeItem(at: url) }

        let first = try await coordinator.transcribeDictation(at: url, backend: .parakeetUnified)
        // The cleanup writes the first letter as a capital.
        #expect(first.text == "Invented text")
        await coordinator.testingDrainModelUses()
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 0)

        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        // The readiness flag says a release happened, so a dictation key down starts loading.
        #expect(await coordinator.modelsReleasedAfterIdle)

        // The next dictation loads the model by itself and answers the same text.
        let second = try await coordinator.transcribeDictation(at: url, backend: .parakeetUnified)
        #expect(second.text == first.text)
        #expect(prepares.read() >= 2)
        #expect(!(await coordinator.modelsReleasedAfterIdle))
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("a use that throws still ends, and a later pause releases")
    @MainActor
    func useThatThrows() async throws {
        let clock = InventedClock(start)
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        await coordinator.testingInstallASR(prepare: { _ in throw InventedFailure() }, infer: { _, _ in
            .init(text: "", segments: [])
        })
        do {
            try await coordinator.preloadRequired(backend: .parakeetUnified, includeMeetingHelpers: false)
            Issue.record("the invented preparation should throw")
        } catch is InventedFailure {
            // The invented preparation fails on purpose.
        }
        await coordinator.testingDrainModelUses()
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 0)
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("no release while a dictation use runs")
    @MainActor
    func noneDuringDictation() async throws {
        let clock = InventedClock(start)
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        let gate = TestGate()
        await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, _ in
            await gate.wait()
            return .init(text: "invented text", segments: [])
        })
        let url = try Self.silentWAV()
        defer { try? FileManager.default.removeItem(at: url) }

        let transcribing = Task { try await coordinator.transcribeDictation(at: url, backend: .parakeetUnified) }
        for _ in 0..<100 {
            if await coordinator.idleKeeper.snapshot().activeUseCount > 0 { break }
            await Task.yield()
        }
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 1)
        clock.advance(by: 3_600)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 0)
        gate.openGate()
        let result = try await transcribing.value
        // The cleanup writes the first letter as a capital.
        #expect(result.text == "Invented text")
        await coordinator.testingDrainModelUses()
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("a Nemotron load during the idle release waits for it and decodes")
    @MainActor
    @available(macOS 15, *)
    func nemotronLoadDuringReleaseWaits() async throws {
        let clock = InventedClock(start)
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, _ in
            .init(text: "invented text", segments: [])
        })
        // One dictation use arms the keeper, so the pause can start a release.
        try await coordinator.preloadRequired(backend: .parakeetUnified, includeMeetingHelpers: false)
        await coordinator.testingDrainModelUses()
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 0)

        let gate = TestGate()
        let loading = LockedFlag()
        let transcriber = Nemotron35StreamingTranscriber(modelLoader: { _, _ in
            loading.set()
            await gate.wait()
            return Nemotron35StreamingTranscriber.Models(revision: "test", tokenizer: [:]) { _, _, _ in [] }
        }, revision: { "test" })
        await coordinator.testingInstallNemotron(transcriber)

        // The streaming start loads while the pause is over.
        let load = Task { try await coordinator.getLoadedNemotron35Transcriber() }
        for _ in 0..<100 {
            if loading.read() { break }
            await Task.yield()
        }
        #expect(loading.read())
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        // The load holds a use, so no release may start beneath it.
        #expect(await coordinator.idleKeeper.snapshot().isReleasing == false)
        gate.openGate()
        let loaded = try await load.value
        await coordinator.testingDrainIdleRelease()
        // No release ran beneath the load, so the model is still there.
        var state = try await loaded.makeStreamState()
        let text = try await loaded.transcribeChunk(
            samples: [Float](repeating: 0, count: loaded.chunkSamples), state: &state)
        #expect(text == "")
        await coordinator.testingDrainModelUses()
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 0)
        // Once the use ended, the pause releases again.
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("a streaming session holds one use and ends it exactly once")
    @MainActor
    func streamingSessionUseEndsExactlyOnce() async {
        let clock = InventedClock(start)
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        let session = UUID()
        await coordinator.beginNemotronStreamingSession(session)
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 1)
        // A second begin shares the open use instead of stacking another.
        await coordinator.beginNemotronStreamingSession(session)
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 1)
        // The pause cannot release beneath the session.
        clock.advance(by: 3_600)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 0)
        // The next session begins before the end of this one arrives, and keeps its own use.
        let next = UUID()
        await coordinator.beginNemotronStreamingSession(next)
        await coordinator.endNemotronStreamingSession(session)
        await coordinator.testingDrainModelUses()
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 1)
        await coordinator.endNemotronStreamingSession(next)
        await coordinator.testingDrainModelUses()
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 0)
        // A second end is a no-op, not a crash.
        await coordinator.endNemotronStreamingSession(session)
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 0)
        // The pause releases once the session let go.
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("availability answers stay nil when no release happened")
    @MainActor
    func availabilityWithoutRelease() async {
        let coordinator = TranscriptionCoordinator(foregroundActivity: { false })
        // No release let go of anything, so asking must not load a helper by itself.
        #expect(await coordinator.getVadManager() == nil)
        #expect(await coordinator.getDiarizerManager() == nil)
    }

    @Test("the idle release lets go of Gemma once and the next use prepares again")
    @MainActor
    func gemmaIdleReleaseAndReprepare() async throws {
        let clock = InventedClock(start)
        let gate = GemmaRecordingPreparationGate()
        let gemmaShutdowns = LockedCounter()
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            gemmaIdleReleased: { _ = gate.forgetGemmaPlans() },
            gemmaSharedEnginesBusy: { false },
            gemmaSharedShutdown: { gemmaShutdowns.increment() },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        let prepares = LockedCounter()
        await coordinator.testingInstallASR(prepare: { _ in prepares.increment() }, infer: { _, _ in
            .init(text: "invented text", segments: [])
        })
        // A Gemma preparation arms the keeper, so the pause can start a release.
        try await coordinator.preloadRequired(backend: .gemma4E2BLiteRT, includeMeetingHelpers: false)
        await coordinator.testingDrainModelUses()
        #expect(prepares.read() == 1)

        // The recording gate holds the plan ready, as a finished preparation leaves it.
        let plan = GemmaPreparationPlan(dictation: .e2b, cleanup: nil, quill: nil)
        #expect(!gate.request(plan, prepare: {}, ready: {}, failed: { _ in Issue.record("Unexpected failure") }))
        await gate.waitForPreparation()
        #expect(gate.readyKey == plan.key)
        // A plan for another model is ready too and must survive the release.
        let other = GemmaPreparationPlan(dictation: nil, cleanup: nil, quill: nil, localCleanupKey: "invented")
        #expect(!gate.request(other, prepare: {}, ready: {}, failed: { _ in Issue.record("Unexpected failure") }))
        await gate.waitForPreparation()

        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        // The Gemma release was asked exactly once, through the shared unload path.
        #expect(gemmaShutdowns.read() == 1)
        // The other plan still records at once, without a new preparation.
        #expect(gate.request(other, prepare: { Issue.record("Prepared again") }, ready: {},
            failed: { _ in Issue.record("Unexpected failure") }))

        // The next use prepares again instead of failing on a released model.
        var gatePreparations = 0
        #expect(!gate.request(plan, prepare: { gatePreparations += 1 }, ready: {},
            failed: { _ in Issue.record("Unexpected failure") }))
        await gate.waitForPreparation()
        #expect(gatePreparations == 1)
        try await coordinator.preloadRequired(backend: .gemma4E2BLiteRT, includeMeetingHelpers: false)
        await coordinator.testingDrainModelUses()
        #expect(prepares.read() == 2)
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("a Gemma use in progress holds the idle release")
    @MainActor
    func gemmaUseInProgressHolds() async throws {
        let clock = InventedClock(start)
        let gemmaShutdowns = LockedCounter()
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            gemmaSharedEnginesBusy: { false },
            gemmaSharedShutdown: { gemmaShutdowns.increment() },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        let gate = TestGate()
        await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, _ in
            await gate.wait()
            return .init(text: "invented text", segments: [])
        })
        let url = try Self.silentWAV()
        defer { try? FileManager.default.removeItem(at: url) }

        let transcribing = Task { try await coordinator.transcribeDictation(at: url, backend: .gemma4E2BLiteRT) }
        for _ in 0..<100 {
            if await coordinator.idleKeeper.snapshot().activeUseCount > 0 { break }
            await Task.yield()
        }
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 1)
        clock.advance(by: 3_600)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 0)
        #expect(gemmaShutdowns.read() == 0)
        gate.openGate()
        _ = try await transcribing.value
        await coordinator.testingDrainModelUses()
        // Once the use ended, the pause releases and asks the Gemma release once.
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        await coordinator.testingDrainIdleRelease()
        #expect(gemmaShutdowns.read() == 1)
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("the idle release refuses Gemma while an entry outside the coordinator runs")
    @MainActor
    func gemmaReleaseRefusedWhileOutsideEntryRuns() async throws {
        let clock = InventedClock(start)
        let gemmaShutdowns = LockedCounter()
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            gemmaSharedEnginesBusy: { true },
            gemmaSharedShutdown: { gemmaShutdowns.increment() },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, _ in
            .init(text: "invented text", segments: [])
        })
        try await coordinator.preloadRequired(backend: .gemma4E2BLiteRT, includeMeetingHelpers: false)
        await coordinator.testingDrainModelUses()
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        // The other models let go, but the Gemma release was refused while an
        // entry outside the coordinator holds a shared engine.
        #expect(gemmaShutdowns.read() == 0)
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("the idle release keeps Gemma while a recording gesture is set to it")
    @MainActor
    func gemmaStaysForGesture() async throws {
        let clock = InventedClock(start)
        let gemmaShutdowns = LockedCounter()
        let notices = LockedCounter()
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            gemmaNamedByGesture: { true },
            gemmaIdleReleased: { notices.increment() },
            gemmaSharedEnginesBusy: { false },
            gemmaSharedShutdown: { gemmaShutdowns.increment() },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, _ in
            .init(text: "invented text", segments: [])
        })
        try await coordinator.preloadRequired(backend: .gemma4E2BLiteRT, includeMeetingHelpers: false)
        await coordinator.testingDrainModelUses()
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        // The first dictation after the pause must record, so nothing was let go
        // and the gate was not told to forget its ready plan.
        #expect(gemmaShutdowns.read() == 0)
        #expect(notices.read() == 0)
        await coordinator.idleKeeper.cancelScheduledCheck()
    }

    @Test("a finalization without an outer use still arms the idle pause")
    @MainActor
    func standaloneFinalizationArmsPause() async {
        let clock = InventedClock(start)
        let gemmaShutdowns = LockedCounter()
        let coordinator = TranscriptionCoordinator(
            foregroundActivity: { false },
            gemmaSharedEnginesBusy: { false },
            gemmaSharedShutdown: { gemmaShutdowns.increment() },
            modelIdleClock: clock.read,
            modelIdleInterval: 1_800
        )
        // A drained-stream finalization arrives from the controller without an
        // outer dictation use, and its cleanup can run the Gemma model.
        _ = await coordinator.finalizeDictationTranscript(
            .init(text: "invented text", segments: []), backend: .gemma4E2BLiteRT)
        await coordinator.testingDrainModelUses()
        #expect(await coordinator.idleKeeper.snapshot().activeUseCount == 0)
        // The finalization held a use of its own, so the pause started when it
        // ended and the release now runs, Gemma included.
        clock.advance(by: 1_800)
        await coordinator.idleKeeper.checkIdle()
        #expect(await coordinator.idleKeeper.snapshot().releaseCount == 1)
        await coordinator.testingDrainIdleRelease()
        #expect(gemmaShutdowns.read() == 1)
        await coordinator.idleKeeper.cancelScheduledCheck()
    }
}
