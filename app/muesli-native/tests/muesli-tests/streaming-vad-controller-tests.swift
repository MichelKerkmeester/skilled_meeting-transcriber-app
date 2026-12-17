// ───────────────────────────────────────────────────────────────
// MODULE: Streaming Vad Controller Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
import Testing
@testable import MuesliNativeApp

private actor StreamingVadTestProbe {
    private(set) var processedCount = 0
    private(set) var inFlightCount = 0
    private(set) var maxConcurrentCount = 0
    private(set) var boundaryCount = 0

    func processingStarted() {
        inFlightCount += 1
        maxConcurrentCount = max(maxConcurrentCount, inFlightCount)
    }

    func processingFinished() {
        inFlightCount = max(0, inFlightCount - 1)
        processedCount += 1
    }

    func boundaryTriggered() {
        boundaryCount += 1
    }
}

private final class StreamingVadBoundaryProbe: @unchecked Sendable {
    private let lock = NSLock()
    private var countStorage = 0

    var count: Int {
        lock.withLock { countStorage }
    }

    func boundaryTriggered() {
        lock.withLock {
            countStorage += 1
        }
    }
}

private final class StreamingVadEventScript: @unchecked Sendable {
    private let lock = NSLock()
    private var queue: [VadStreamEvent.Kind] = []

    var remaining: Int {
        lock.withLock { queue.count }
    }

    func push(_ kind: VadStreamEvent.Kind) {
        lock.withLock { queue.append(kind) }
    }

    func next() -> VadStreamEvent? {
        lock.withLock {
            guard !queue.isEmpty else { return nil }
            return VadStreamEvent(kind: queue.removeFirst(), sampleIndex: VadManager.chunkSize)
        }
    }
}

private final class StreamingVadTestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current = Date(timeIntervalSince1970: 1_000_000)

    var now: Date {
        lock.withLock { current }
    }

    func advance(by seconds: TimeInterval) {
        lock.withLock { current = current.addingTimeInterval(seconds) }
    }
}

private final class StreamingVadGate: @unchecked Sendable {
    private let lock = NSLock()
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        let alreadyOpen = lock.withLock { isOpen }
        guard !alreadyOpen else { return }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let resumeNow = lock.withLock { () -> Bool in
                if isOpen { return true }
                waiters.append(continuation)
                return false
            }
            if resumeNow { continuation.resume() }
        }
    }

    func open() {
        let pending = lock.withLock {
            isOpen = true
            let pending = waiters
            waiters.removeAll()
            return pending
        }
        for continuation in pending { continuation.resume() }
    }
}

/// A manual rotation timer: the test decides when the maximum-duration check fires.
private final class ManualVadRotationTimer: VadRotationTimer, @unchecked Sendable {
    private let lock = NSLock()
    private var fireHandler: (@Sendable () -> Void)?
    private var intervals: [TimeInterval] = []
    private var nextFireDate: Date?

    var scheduledIntervals: [TimeInterval] {
        lock.withLock { intervals }
    }

    var scheduledFireDate: Date? {
        lock.withLock { nextFireDate }
    }

    func schedule(interval: TimeInterval, fire: @escaping @Sendable () -> Void) {
        lock.withLock {
            intervals.append(interval)
            fireHandler = fire
        }
    }

    func cancel() {
        lock.withLock {
            fireHandler = nil
        }
    }

    func setFireDate(_ date: Date) {
        lock.withLock {
            nextFireDate = date
        }
    }

    func fire() {
        let handler = lock.withLock { fireHandler }
        handler?()
    }
}

private func waitForProcessed(_ probe: StreamingVadTestProbe, atLeast count: Int) async {
    while await probe.processedCount < count {
        await Task.yield()
    }
}

private func waitForBoundary(_ probe: StreamingVadBoundaryProbe, atLeast target: Int) async {
    while probe.count < target {
        await Task.yield()
    }
}

@Suite("StreamingVadController", .serialized)
struct StreamingVadControllerTests {
    @Test("serializes streaming VAD processing to a single in-flight chunk", .timeLimit(.minutes(1)))
    func serializesChunkProcessing() async throws {
        let probe = StreamingVadTestProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 3600,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                await Task.yield()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: nil, probability: 0.0)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.start()
        for _ in 0..<10 {
            controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        }

        await waitForProcessed(probe, atLeast: 10)
        controller.stop()

        #expect(await probe.processedCount == 10)
        #expect(await probe.maxConcurrentCount == 1)
        #expect(timer.scheduledIntervals == [3600])
    }

    @Test("buffers chunks that arrive before stream state initialization completes", .timeLimit(.minutes(1)))
    func buffersChunksBeforeStateReady() async throws {
        let probe = StreamingVadTestProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let ready = StreamingVadGate()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 3600,
            makeInitialState: {
                await ready.wait()
                return VadStreamState.initial()
            },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                await Task.yield()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: nil, probability: 0.0)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.start()
        for _ in 0..<3 {
            controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        }
        await Task.yield()
        #expect(await probe.processedCount == 0)
        ready.open()

        await waitForProcessed(probe, atLeast: 3)
        controller.stop()

        #expect(await probe.processedCount == 3)
        #expect(await probe.maxConcurrentCount == 1)
    }

    @Test("emits a chunk boundary when streaming VAD detects speech end", .timeLimit(.minutes(1)))
    func emitsChunkBoundaryOnSpeechEnd() async throws {
        let probe = StreamingVadTestProbe()
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 3600,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                await probe.processingFinished()
                return VadStreamResult(
                    state: state,
                    event: VadStreamEvent(kind: .speechEnd, sampleIndex: VadManager.chunkSize),
                    probability: 0.05
                )
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))

        await waitForBoundary(boundaryProbe, atLeast: 1)
        controller.stop()

        #expect(boundaryProbe.count == 1)
    }

    @Test("ignores stale VAD results after stop and restart", .timeLimit(.minutes(1)))
    func ignoresStaleResultsAfterRestart() async throws {
        let probe = StreamingVadTestProbe()
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let pending = StreamingVadGate()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 3600,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                await pending.wait()
                await probe.processingFinished()
                return VadStreamResult(
                    state: state,
                    event: VadStreamEvent(kind: .speechEnd, sampleIndex: VadManager.chunkSize),
                    probability: 0.05
                )
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        while await probe.inFlightCount == 0 {
            await Task.yield()
        }

        controller.stop()
        controller.start()
        pending.open()

        await waitForProcessed(probe, atLeast: 1)
        for _ in 0..<20 { await Task.yield() }
        controller.stop()

        #expect(await probe.processedCount == 1)
        #expect(boundaryProbe.count == 0)
    }

    @Test("stale drainer does not clear restarted session queue", .timeLimit(.minutes(1)))
    func staleDrainerDoesNotClearRestartedSessionQueue() async throws {
        let probe = StreamingVadTestProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let pending = StreamingVadGate()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 3600,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                await pending.wait()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: nil, probability: 0.0)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.start()
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        while await probe.inFlightCount == 0 {
            await Task.yield()
        }

        controller.stop()
        controller.start()
        for _ in 0..<3 {
            controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        }
        pending.open()

        await waitForProcessed(probe, atLeast: 4)
        controller.stop()

        #expect(await probe.processedCount == 4)
    }

    @Test("a forced rotation during speech waits for the end of speech", .timeLimit(.minutes(1)))
    func forcedRotationWaitsForSpeechEnd() async throws {
        let probe = StreamingVadTestProbe()
        let script = StreamingVadEventScript()
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 1.0,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                let event = script.next()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: event, probability: 0.5)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        script.push(.speechStart)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        // A second chunk confirms the drainer applied the speech start before the timer fires.
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForProcessed(probe, atLeast: 2)

        // Speech is still active, so the forced cut at the maximum must wait.
        clock.advance(by: 1.0)
        timer.fire()
        #expect(boundaryProbe.count == 0)

        script.push(.speechEnd)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForBoundary(boundaryProbe, atLeast: 1)
        controller.stop()

        #expect(boundaryProbe.count == 1)
    }

    @Test("a pending rotation is forced at the hard limit when speech never ends", .timeLimit(.minutes(1)))
    func pendingRotationIsForcedAtHardLimit() async throws {
        let probe = StreamingVadTestProbe()
        let script = StreamingVadEventScript()
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 1.0,
            hardLimitExtension: 2.0,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                let event = script.next()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: event, probability: 0.5)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        script.push(.speechStart)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForProcessed(probe, atLeast: 2)

        clock.advance(by: 1.0)
        timer.fire()
        // Speech never ends, so the pending cut is still held short of the hard limit.
        #expect(boundaryProbe.count == 0)

        clock.advance(by: 2.0)
        timer.fire()
        await waitForBoundary(boundaryProbe, atLeast: 1)
        controller.stop()

        #expect(boundaryProbe.count == 1)
    }

    @Test("a forced rotation during silence is immediate", .timeLimit(.minutes(1)))
    func forcedRotationDuringSilenceIsImmediate() async throws {
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 1.0,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                VadStreamResult(state: state, event: nil, probability: 0.5)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        clock.advance(by: 1.0)
        timer.fire()
        await waitForBoundary(boundaryProbe, atLeast: 1)
        controller.stop()

        // Nothing is speaking, so the forced cut was free to fire without waiting.
        #expect(boundaryProbe.count == 1)
    }

    @Test("a pending rotation does not survive stop and start", .timeLimit(.minutes(1)))
    func pendingRotationDoesNotSurviveRestart() async throws {
        let probe = StreamingVadTestProbe()
        let script = StreamingVadEventScript()
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0.5,
            maxChunkDuration: 1.0,
            hardLimitExtension: 5,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                let event = script.next()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: event, probability: 0.5)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        script.push(.speechStart)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForProcessed(probe, atLeast: 2)

        clock.advance(by: 1.0)
        timer.fire()

        controller.stop()
        controller.start()
        script.push(.speechEnd)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        // A second chunk confirms the restarted session applied the speech end before the check.
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForProcessed(probe, atLeast: 4)
        controller.stop()

        // The restarted session is younger than the minimum duration, so a pending flag that survived would cut here.
        #expect(boundaryProbe.count == 0)
    }

    @Test("a speech end clears the speech state so the next cut in silence is immediate", .timeLimit(.minutes(1)))
    func speechEndClearsSpeechState() async throws {
        let probe = StreamingVadTestProbe()
        let script = StreamingVadEventScript()
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 1.0,
            hardLimitExtension: 5,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                let event = script.next()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: event, probability: 0.5)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        script.push(.speechStart)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForProcessed(probe, atLeast: 2)

        clock.advance(by: 1.0)
        timer.fire()

        script.push(.speechEnd)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForBoundary(boundaryProbe, atLeast: 1)

        clock.advance(by: 1.0)
        timer.fire()
        await waitForBoundary(boundaryProbe, atLeast: 2)
        controller.stop()

        // With no speech the timer must cut again at once, a speech state that stayed set would defer for the whole hard limit.
        #expect(boundaryProbe.count >= 2)
    }

    @Test("a speech end consumes the pending cut so a later speech is not cut at once", .timeLimit(.minutes(1)))
    func speechEndConsumesPendingCut() async throws {
        let probe = StreamingVadTestProbe()
        let script = StreamingVadEventScript()
        let boundaryProbe = StreamingVadBoundaryProbe()
        let clock = StreamingVadTestClock()
        let timer = ManualVadRotationTimer()
        let controller = StreamingVadController(
            minChunkDuration: 0,
            maxChunkDuration: 1.0,
            hardLimitExtension: 5,
            makeInitialState: { VadStreamState.initial() },
            processStreamChunk: { _, state in
                await probe.processingStarted()
                let event = script.next()
                await probe.processingFinished()
                return VadStreamResult(state: state, event: event, probability: 0.5)
            },
            now: { clock.now },
            rotationTimer: timer,
            deliverOnMain: { work in work() }
        )

        controller.onChunkBoundary = {
            boundaryProbe.boundaryTriggered()
        }

        controller.start()
        script.push(.speechStart)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForProcessed(probe, atLeast: 2)

        clock.advance(by: 1.0)
        timer.fire()

        script.push(.speechEnd)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForBoundary(boundaryProbe, atLeast: 1)

        script.push(.speechStart)
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        controller.processAudio([Float](repeating: 0, count: VadManager.chunkSize))
        await waitForProcessed(probe, atLeast: 5)

        clock.advance(by: 1.0)
        timer.fire()
        controller.stop()

        // The pending flag was spent by the speech end, so the timer defers again instead of cutting inside the new speech.
        #expect(boundaryProbe.count == 1)
    }
}
