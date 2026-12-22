// ───────────────────────────────────────────────────────────────
// MODULE: Streaming Vad Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import FluidAudio
import Foundation
import os

// MARK: - 2. ROTATION TIMER
/// The repeating timer that checks the maximum chunk duration.
protocol VadRotationTimer: AnyObject {
    /// Starts a repeating timer at `interval` that calls `fire` when it elapses.
    func schedule(interval: TimeInterval, fire: @escaping @Sendable () -> Void)
    /// Cancels the running timer and any pending schedule.
    func cancel()
    /// Moves the next fire to `date`.
    func setFireDate(_ date: Date)
}

/// The live rotation timer on the main run loop. A test uses its own timer and fires it explicitly.
final class MainRunLoopVadRotationTimer: VadRotationTimer, @unchecked Sendable {
    private struct State {
        var timer: Timer?
        var generation = 0
    }

    private let lock = OSAllocatedUnfairLock(initialState: State())

    func schedule(interval: TimeInterval, fire: @escaping @Sendable () -> Void) {
        let generation = lock.withLock { state -> Int in
            state.generation += 1
            return state.generation
        }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let shouldCreate = self.lock.withLock { state -> Bool in
                guard state.generation == generation else { return false }
                state.timer?.invalidate()
                state.timer = nil
                return true
            }
            guard shouldCreate else { return }
            let timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in fire() }
            let current = self.lock.withLock { state -> Bool in
                guard state.generation == generation else { return false }
                state.timer = timer
                return true
            }
            if !current { timer.invalidate() }
        }
    }

    func cancel() {
        let timer = lock.withLock { state -> Timer? in
            state.generation += 1
            let timer = state.timer
            state.timer = nil
            return timer
        }
        if let timer {
            DispatchQueue.main.async { timer.invalidate() }
        }
    }

    func setFireDate(_ date: Date) {
        let generation = lock.withLock { $0.generation }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.lock.withLock { state in
                guard state.generation == generation else { return }
                state.timer?.fireDate = date
            }
        }
    }
}

// MARK: - 3. STREAMING VAD CONTROLLER
/// Bridges real-time meeting audio to VadManager's streaming API.
///
/// The key requirement here is single-flight state ownership: exactly one chunk
/// may be processed against the mutable stream state at a time. Chunks can
/// arrive faster than VAD inference finishes, so we queue them and drain
/// serially rather than spawning overlapping Tasks that race the same state.
final class StreamingVadController: @unchecked Sendable {
    /// Called when VAD detects a natural chunk boundary.
    /// Delivery is not main-thread guaranteed; handlers must dispatch before
    /// touching queue- or actor-isolated state.
    var onChunkBoundary: (() -> Void)?

    private struct State {
        var generation = 0
        var drainerEpoch = 0
        var isActive = false
        var isDraining = false
        var pendingChunks: [[Float]] = []
        var streamState: VadStreamState?
        var lastRotationTime: Date?
        var isSpeechActive = false
        var rotationPending = false
    }

    private let lock = OSAllocatedUnfairLock(initialState: State())
    private let makeInitialState: @Sendable () async -> VadStreamState
    private let processStreamChunk: @Sendable ([Float], VadStreamState) async throws -> VadStreamResult
    private let now: () -> Date
    private let rotationTimer: any VadRotationTimer
    /// Runs the boundary callbacks on the main queue. A test runs them inline on the drainer's task.
    private let deliverOnMain: (@escaping @Sendable () -> Void) -> Void
    private let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "StreamingVadController")

    /// Minimum chunk duration before allowing rotation (prevents rapid flipping).
    private let minChunkDuration: TimeInterval
    /// Maximum chunk duration before a cut is forced. A cut that falls inside speech
    /// waits for the end of speech for up to hardLimitExtension more.
    private let maxChunkDuration: TimeInterval
    /// Extra time a cut may wait for the end of speech once the maximum
    /// duration has passed (the hard limit is max plus this value).
    private let hardLimitExtension: TimeInterval

    convenience init(vadManager: VadManager) {
        self.init(
            minChunkDuration: 3.0,
            // Keep live transcript latency bounded by forcing shorter meeting chunks.
            maxChunkDuration: 5.0,
            makeInitialState: { await vadManager.makeStreamState() },
            processStreamChunk: { samples, state in
                try await vadManager.processStreamingChunk(samples, state: state)
            }
        )
    }

    internal init(
        minChunkDuration: TimeInterval,
        maxChunkDuration: TimeInterval,
        hardLimitExtension: TimeInterval = 3.0,
        makeInitialState: @escaping @Sendable () async -> VadStreamState,
        processStreamChunk: @escaping @Sendable ([Float], VadStreamState) async throws -> VadStreamResult,
        now: @escaping () -> Date = Date.init,
        rotationTimer: (any VadRotationTimer)? = nil,
        deliverOnMain: @escaping (@escaping @Sendable () -> Void) -> Void = { work in
            DispatchQueue.main.async { work() }
        }
    ) {
        self.minChunkDuration = minChunkDuration
        self.maxChunkDuration = maxChunkDuration
        self.hardLimitExtension = hardLimitExtension
        self.makeInitialState = makeInitialState
        self.processStreamChunk = processStreamChunk
        self.now = now
        self.rotationTimer = rotationTimer ?? MainRunLoopVadRotationTimer()
        self.deliverOnMain = deliverOnMain
    }

    func start() {
        let startGeneration = lock.withLock { state -> Int? in
            guard !state.isActive else { return nil }
            state.generation += 1
            state.isActive = true
            state.isDraining = false
            state.pendingChunks.removeAll(keepingCapacity: true)
            state.streamState = nil
            state.lastRotationTime = self.now()
            state.isSpeechActive = false
            state.rotationPending = false
            return state.generation
        }
        guard let startGeneration else { return }

        Task { [weak self] in
            guard let self else { return }
            let initialState = await self.makeInitialState()
            let shouldKickDrain = self.lock.withLock { state in
                guard state.isActive, state.generation == startGeneration else { return false }
                state.streamState = initialState
                return !state.pendingChunks.isEmpty
            }
            if shouldKickDrain {
                self.startDrainIfNeeded()
            }
        }

        rotationTimer.cancel()
        rotationTimer.schedule(interval: maxChunkDuration) { [weak self] in
            self?.handleMaxDurationTimer()
        }
    }

    func stop() {
        lock.withLock { state in
            state.isActive = false
            state.isSpeechActive = false
            state.rotationPending = false
            state.pendingChunks.removeAll(keepingCapacity: false)
            state.streamState = nil
        }
        rotationTimer.cancel()
    }

    /// Feed a chunk of Float audio samples (typically 4096 samples = 256ms at 16kHz).
    func processAudio(_ samples: [Float]) {
        guard !samples.isEmpty else { return }

        let shouldStart = lock.withLock { state in
            guard state.isActive else { return false }
            state.pendingChunks.append(samples)
            return state.streamState != nil && !state.isDraining
        }

        if shouldStart {
            startDrainIfNeeded()
        }
    }

    /// Notify that an external rotation just happened.
    func notifyRotation() {
        let time = now()
        lock.withLock { state in
            state.lastRotationTime = time
            state.rotationPending = false
        }
        rotationTimer.setFireDate(time.addingTimeInterval(maxChunkDuration))
    }

    private enum TimerOutcome {
        case none
        case deferCut
        case rotate
    }

    private func handleMaxDurationTimer() {
        let outcome = lock.withLock { state -> TimerOutcome in
            guard state.isActive else { return .none }
            let time = self.now()
            let elapsed = time.timeIntervalSince(state.lastRotationTime ?? time)
            guard elapsed >= self.minChunkDuration else { return .none }
            guard state.isSpeechActive, !state.rotationPending else {
                state.rotationPending = false
                state.lastRotationTime = time
                return .rotate
            }
            state.rotationPending = true
            return .deferCut
        }

        switch outcome {
        case .none:
            return
        case .deferCut:
            // A forced cut mid-speech splits a word, so wait for the end of speech
            // and only cut anyway once the hard limit passes.
            rotationTimer.setFireDate(now().addingTimeInterval(hardLimitExtension))
            fputs("[vad] max chunk duration reached during speech, waiting for speech end\n", stderr)
        case .rotate:
            fputs("[vad] max chunk duration reached, forcing rotation\n", stderr)
            deliverOnMain { [weak self] in
                guard let self else { return }
                self.onChunkBoundary?()
                self.rotationTimer.setFireDate(self.now().addingTimeInterval(self.maxChunkDuration))
            }
        }
    }

    private func startDrainIfNeeded() {
        let drainerEpoch = lock.withLock { state -> Int? in
            guard state.isActive, state.streamState != nil, !state.isDraining else { return nil }
            guard !state.pendingChunks.isEmpty else { return nil }
            state.drainerEpoch += 1
            state.isDraining = true
            return state.drainerEpoch
        }
        guard let drainerEpoch else { return }

        Task { [weak self] in
            await self?.drainQueue(drainerEpoch: drainerEpoch)
        }
    }

    private func drainQueue(drainerEpoch: Int) async {
        while true {
            let next: (generation: Int, chunk: [Float], streamState: VadStreamState)? = lock.withLock { state in
                guard state.isActive, state.isDraining, state.drainerEpoch == drainerEpoch else {
                    if !state.isActive {
                        state.isDraining = false
                        state.pendingChunks.removeAll(keepingCapacity: false)
                    }
                    return nil
                }
                guard let streamState = state.streamState else {
                    state.isDraining = false
                    return nil
                }
                guard !state.pendingChunks.isEmpty else {
                    state.isDraining = false
                    return nil
                }
                return (state.generation, state.pendingChunks.removeFirst(), streamState)
            }

            guard let next else { return }

            do {
                let result = try await processStreamChunk(next.chunk, next.streamState)

                let shouldRotate = lock.withLock { state in
                    guard state.isActive, state.generation == next.generation else { return false }
                    state.streamState = result.state

                    if result.event?.kind == .speechStart {
                        state.isSpeechActive = true
                        return false
                    }

                    guard let event = result.event, event.kind == .speechEnd else {
                        return false
                    }

                    state.isSpeechActive = false
                    if state.rotationPending {
                        state.rotationPending = false
                        state.lastRotationTime = self.now()
                        return true
                    }

                    let time = self.now()
                    let elapsed = time.timeIntervalSince(state.lastRotationTime ?? time)
                    guard elapsed >= self.minChunkDuration else { return false }
                    state.lastRotationTime = time
                    return true
                }

                if shouldRotate {
                    fputs("[vad] speech end detected, rotating chunk\n", stderr)
                    deliverOnMain { [weak self] in
                        guard let self else { return }
                        self.onChunkBoundary?()
                        self.rotationTimer.setFireDate(self.now().addingTimeInterval(self.maxChunkDuration))
                    }
                }
            } catch {
                logger.error("streaming VAD chunk failed: \(String(describing: error), privacy: .public)")
                fputs("[vad] streaming chunk failed: \(error)\n", stderr)
            }
        }
    }
}
