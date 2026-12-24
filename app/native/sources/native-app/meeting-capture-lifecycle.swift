// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Lifecycle
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import os
import TranscriberCore

// MARK: - 2. MEETING CAPTURE PHASE
/// The meeting's capture phase. Controller, detector and session consume this
/// value; native recorder replacement states remain private to the recorders.
enum MeetingCapturePhase: Equatable {
    case preparing, capturing, paused, stopping, stopped

    var isRecording: Bool { self == .capturing || self == .paused }
    var acceptsSamples: Bool { self == .preparing || self == .capturing }
    var isEnding: Bool { self == .stopping || self == .stopped }
}

// MARK: - 3. MEETING CAPTURE LIFECYCLE
/// Owns the native capture lifetime, including a partially completed start.
/// State never waits for a driver. Each driver's stop waits only for that
/// driver's outstanding start; the other track can retire independently. A call
/// tap that never answered its start retires on its own and holds nothing back.
final class MeetingCaptureLifecycle: @unchecked Sendable {
    enum StartError: LocalizedError {
        case timedOut
        /// The device failed and gave only a code or an internal text, which goes to the log.
        case microphoneFailed
        var errorDescription: String? {
            switch self {
            case .timedOut: return "The microphone did not start in time."
            case .microphoneFailed: return "The microphone could not start."
            }
        }

        /// The error a person can read for a failed microphone. Words of its own stay. The audio graph
        /// puts the internal reason of an exception where words belong, so those do not count.
        static func readable(_ error: Error) -> Error {
            if error is CancellationError || error is StartError { return error }
            let plain = error as NSError
            let own = (error as? LocalizedError)?.errorDescription ?? plain.userInfo[NSLocalizedDescriptionKey] as? String
            let hasWords = own?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            return hasWords && plain.domain != "TranscriberAudioGraph" ? error : microphoneFailed
        }
    }

    private struct State {
        var phase: MeetingCapturePhase = .preparing
        var microphoneOperation: Task<Void, Error>?
        var systemOperation: Task<Void, Error>?
        var waiter: CheckedContinuation<Void, Error>?
        /// Seconds the start may still take. Time in which macOS shows a question is not taken off.
        var startBudget: TimeInterval = 0
        var isWatching = false
        /// Between asking for the call tap and knowing what came of it, with every new try after a
        /// question in between.
        var systemStartPending = false
        /// macOS showed a question during the start that is under way.
        var questionDuringSystemStart = false
        /// True once macOS lets the call tap hear or the tap gave a sound. A refused tap starts
        /// without an error and gives zeros, so a start alone proves nothing.
        var isSystemHeard = false
        /// Zeros the tap gave before that. They are in its own file and not in the recording.
        var unheardSystemFrames: Int64 = 0
        /// How long the open tap has been quiet, without pauses and open questions.
        var quietFor: TimeInterval = 0
        /// While a tap that never gave a sound makes way for a new one.
        var isReplacingTap = false
        /// The tap runs and nobody knows yet whether it hears anything.
        var isJudgingTap: Bool {
            !systemStartPending && !isSystemHeard && systemAudioActive && status.systemAudio == .starting
        }
        var waitsForSystemAudio: Bool { !phase.isEnding && systemAudioActive }
        var status = MeetingCaptureStatus()
        var shutdown: Task<MeetingCaptureShutdown.Result, Never>?
        var drainsMicrophoneOnStop = false
        var microphoneDeliveryClosed = false
        var pendingMicrophoneBoundaries = 0
        var microphoneIntervalStart: Int64 = 0
        var nativeStopDrainRange: Range<Int64>?
        /// False for an in-person meeting, which never opens the call tap.
        var systemAudioActive = true
    }
    private let state = OSAllocatedUnfairLock(initialState: State())
    private let microphone: MeetingMicRecording
    private let systemAudio: SystemAudioCapturing
    private let microphoneClock: () -> Int64
    private let isQuestionOpen: @Sendable () -> Bool
    private let quietLimit: TimeInterval
    private let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingCapture")
    private let statusQueue = DispatchQueue(label: "com.skilled.transcriber.meeting-capture-status")
    /// Status queue only.
    private var publishedStatus = MeetingCaptureStatus()
    /// How often a wait looks for an open question, and how long the microphone lets the call tap
    /// go first. Together they start side by side, as the echo canceller prefers.
    private static let watchInterval: TimeInterval = 0.25
    private static let systemAudioGrace: TimeInterval = 1
    /// Install before start. Called on a private queue with the newest status.
    var onStatusChanged: ((MeetingCaptureStatus) -> Void)?
    /// Install before start. Called right before the microphone starts without the call tap.
    var onSystemAudioLate: (() -> Void)?
    /// Install before start. Called before every start of the call tap, because a recorder drops
    /// its receiver when it stops or fails to start.
    var onSystemAudioOpening: (() -> Void)?
    private let completion = OSAllocatedUnfairLock<() -> Void>(initialState: {})
    var onQuiesced: () -> Void {
        get { completion.withLock { $0 } }
        set { completion.withLock { $0 = newValue } }
    }

    init(microphone: MeetingMicRecording, systemAudio: SystemAudioCapturing,
         microphoneClock: @escaping () -> Int64 = { MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time()) },
         includeSystemAudio: Bool = true,
         isQuestionOpen: @escaping @Sendable () -> Bool = { false },
         quietLimit: TimeInterval = 10,
         onQuiesced: @escaping () -> Void = {}) {
        self.microphone = microphone
        self.systemAudio = systemAudio
        self.microphoneClock = microphoneClock
        self.isQuestionOpen = isQuestionOpen
        self.quietLimit = quietLimit
        self.onQuiesced = onQuiesced
        state.withLock {
            $0.microphoneIntervalStart = microphoneClock()
            $0.systemAudioActive = includeSystemAudio
        }
        microphone.setSampleAdmissionCheck { [weak self] in
            self?.acceptsLiveSamples ?? false
        }
        microphone.setNativeStopDrainRange { [weak self] in
            guard let self else { return nil }
            return self.state.withLock { state in
                guard !state.microphoneDeliveryClosed, state.pendingMicrophoneBoundaries == 0 else { return nil }
                if state.phase.acceptsSamples {
                    // A child also stops during live route/health handoff. Its
                    // native-held PCM still belongs to this capture interval;
                    // MeetingMicrophoneDelivery applies the old/new cutover.
                    // Resume changes the lower bound, so it cannot reopen a
                    // previous interval. Pause admits no new native buffers.
                    let end = max(state.microphoneIntervalStart, self.microphoneClock())
                    return state.microphoneIntervalStart..<end
                }
                // Stop uses the first request's frozen boundary, never "now".
                return state.phase == .stopping ? state.nativeStopDrainRange : nil
            }
        }
    }

    var phase: MeetingCapturePhase { state.withLock { $0.phase } }
    var isEnding: Bool { phase.isEnding }
    var status: MeetingCaptureStatus { state.withLock { $0.status } }
    var isMicrophoneDeliveryOpen: Bool { state.withLock { !$0.microphoneDeliveryClosed } }
    /// Seconds of zeros at the head of the call tap's file that never reached the recording.
    var unheardSystemAudio: TimeInterval {
        state.withLock { Double($0.unheardSystemFrames) / Double(MeetingChunkTimingTracker.sampleRate) }
    }

    /// Logical Resume may be visible before the preceding pause fence completes.
    /// Neither native late admission nor the system/AEC stream may cross it.
    var acceptsLiveSamples: Bool {
        state.withLock { !$0.microphoneDeliveryClosed && $0.pendingMicrophoneBoundaries == 0 && $0.phase.acceptsSamples }
    }

    /// Producers reject new paused input at admission, so delayed pre-pause
    /// buffers retain delivery eligibility while paused and during stop.
    /// Already accepted mic buffers can outlive native quiescence; the session
    /// closes this window at its processing-queue barrier, or immediately on discard.
    func acceptsMicrophoneSamples(_ audio: MicrophoneCaptureAudio? = nil) -> Bool {
        return state.withLock {
            !$0.microphoneDeliveryClosed
                && (audio?.admitted == true || ($0.pendingMicrophoneBoundaries == 0
                    && ($0.phase.acceptsSamples || $0.drainsMicrophoneOnStop)))
        }
    }

    /// Shared by the session's AEC/chunk pipeline and capture-to-file tests.
    /// Check the packet receipt on the destination queue, so pause/stop cannot
    /// erase accepted input and discard still wins against queued delivery.
    func enqueueMicrophoneSamples(_ audio: MicrophoneCaptureAudio, on queue: DispatchQueue,
                                  consume: @escaping () -> Void) {
        guard !audio.samples.isEmpty else { return }
        queue.async { [weak self] in
            guard self?.acceptsMicrophoneSamples(audio) == true else { return }
            consume()
        }
    }

    /// System callbacks have no delayed conversion worker. Serialize admission
    /// and queue submission with Pause so accepted reference audio precedes its
    /// AEC/chunk fence, while callbacks during a pending Resume stay excluded.
    /// Zeros of a tap that may not hear anything stay out. Its first sound makes it join.
    func enqueueSystemSamples(_ samples: [Int16], on queue: DispatchQueue, consume: @escaping () -> Void) {
        let joins = state.withLock { state -> Bool in
            guard !state.microphoneDeliveryClosed, state.phase.acceptsSamples,
                  state.pendingMicrophoneBoundaries == 0, !state.isReplacingTap else { return false }
            let joins = !state.isSystemHeard
            if joins {
                guard samples.contains(where: { $0 != 0 }) else {
                    state.unheardSystemFrames += Int64(samples.count)
                    return false
                }
                state.isSystemHeard = true
                if state.systemAudioActive { state.status.systemAudio = .joined }
            }
            queue.async { [weak self] in
                guard self?.isMicrophoneDeliveryOpen == true else { return }
                consume()
            }
            return joins
        }
        if joins { publishStatus() }
    }

    /// Silence the recorder wrote into its file for time it did not capture. It passes the same gate
    /// as the samples behind it. Before the first sound it is part of the zeros at the head of the file.
    func enqueueSystemGap(_ frames: Int, on queue: DispatchQueue, consume: @escaping () -> Void) {
        state.withLock { state in
            guard !state.microphoneDeliveryClosed, state.phase.acceptsSamples,
                  state.pendingMicrophoneBoundaries == 0, !state.isReplacingTap else { return }
            guard state.isSystemHeard else {
                state.unheardSystemFrames += Int64(frames)
                return
            }
            queue.async { [weak self] in
                guard self?.isMicrophoneDeliveryOpen == true else { return }
                consume()
            }
        }
    }

    /// Permanently reject delivery on discard or after the session's final drain
    /// barrier, even if a timed-out native stop is still retiring in the background.
    func finishMicrophoneDelivery() {
        state.withLock { $0.microphoneDeliveryClosed = true }
    }

    /// Returns once the microphone records. The call tap goes first and gets a short head start.
    /// When it is slow, refused or deaf, the microphone starts without it and the tap
    /// joins later, so only the microphone can fail a start. `onTimelineBegan` runs once the
    /// microphone started: from there on each source that is open is due at the latest.
    func start(timeout: TimeInterval = 20, systemAudioGrace: TimeInterval = MeetingCaptureLifecycle.systemAudioGrace,
               onTimelineBegan: @escaping () -> Void = {}) async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let accepted = state.withLock { state in
                    guard state.phase == .preparing, state.waiter == nil,
                          state.microphoneOperation == nil else { return false }
                    state.waiter = continuation
                    state.startBudget = timeout
                    return true
                }
                guard accepted else { continuation.resume(throwing: CancellationError()); return }
                logger.notice("start requested system_audio=\(self.isSystemAudioActive, privacy: .public)")
                watch()
                Task { [self] in
                    do {
                        try await performMicrophoneStart { [microphone] in try microphone.prepare() }
                        if isSystemAudioActive, await openSystemAudio(within: systemAudioGrace) != true, status.systemAudio != .joined {
                            onSystemAudioLate?()
                        }
                        try await performMicrophoneStart { [microphone] in try microphone.start() }
                        if isSystemAudioActive { systemAudio.beginTimeline() }
                        onTimelineBegan()
                        let waiter = state.withLock { state -> CheckedContinuation<Void, Error>? in
                            guard state.phase == .preparing else { return nil }
                            state.phase = .capturing
                            defer { state.waiter = nil }
                            return state.waiter
                        }
                        logger.notice("microphone records system_audio=\(String(describing: self.status.systemAudio), privacy: .public)")
                        waiter?.resume()
                    } catch {
                        let cause = error as NSError
                        logger.error("microphone start failed domain=\(cause.domain, privacy: .public) code=\(cause.code, privacy: .public)")
                        _ = requestStop(error: StartError.readable(error))
                    }
                }
            }
        } onCancel: {
            _ = self.requestStop()
        }
    }

    // MARK: Waiting for a source

    /// Asks for the call tap. True when it records and false when it is refused, both within the
    /// limit. Nil when that is still open: then it joins, or is refused, whenever it is known.
    private func openSystemAudio(within limit: TimeInterval) async -> Bool? {
        let isAccepted = state.withLock { state -> Bool in
            guard !state.phase.isEnding, !state.systemStartPending else { return false }
            state.systemStartPending = true
            state.status.systemAudio = .starting
            return true
        }
        guard isAccepted else { return nil }
        publishStatus()
        watch()
        let settled = Task { [self] in await settleSystemAudio(await startSystemAudio()) }
        return await Self.value(of: settled, within: limit) ?? nil
    }

    /// Starts the call tap, and again after a question that outlived the start. Core Audio gives
    /// up on its own after 30 seconds, so an error while a question is open is no answer yet.
    private func startSystemAudio() async -> Result<Void, Error> {
        while true {
            let start = state.withLock { state -> Task<Void, Error>? in
                guard state.systemAudioActive else { return nil }
                state.questionDuringSystemStart = false
                return enqueue(in: &state, isMicrophone: false) { [self] in try await startTap() }
            }
            guard let start else { return .failure(CancellationError()) }
            let result = await start.result
            guard case .failure = result else { return result }
            let isOpen = isQuestionOpen()
            let asksAgain = state.withLock { state -> Bool in
                // A failed start must not hold back the next one.
                state.systemOperation = nil
                return (isOpen || state.questionDuringSystemStart) && state.waitsForSystemAudio
            }
            guard asksAgain else { return result }
            logger.notice("system audio did not start while macOS asked, trying again after the answer")
            while isQuestionOpen(), state.withLock({ $0.waitsForSystemAudio }) {
                try? await Task.sleep(for: .seconds(Self.watchInterval))
            }
        }
    }

    /// One start of the tap. A tap that is open already never gave a sound and makes way.
    private func startTap() async throws {
        if systemAudio.isRecording {
            let isReplaced = state.withLock { state -> Bool in
                state.isReplacingTap = !state.isSystemHeard
                return state.isReplacingTap
            }
            guard isReplaced else { return }
        }
        let access = try await Self.onDriverQueue { [self] in
            if systemAudio.isRecording { _ = closeTap() }
            onSystemAudioOpening?()
            return systemAudio.access
        }
        state.withLock {
            $0.isReplacingTap = false
            $0.unheardSystemFrames = 0
            $0.quietFor = 0
            if access == .allowed { $0.isSystemHeard = true }
        }
        try await systemAudio.start()
    }

    /// Stops the tap. The file of one that never gave a sound holds only zeros and goes with it.
    private func closeTap() -> URL? {
        guard let url = systemAudio.stop() else { return nil }
        if state.withLock({ $0.isSystemHeard }) { return url }
        try? FileManager.default.removeItem(at: url)
        return nil
    }

    private func settleSystemAudio(_ result: Result<Void, Error>) async -> Bool? {
        let access = await readAccess()
        let isOpen = isQuestionOpen()
        let joined = state.withLock { state -> Bool? in
            state.systemStartPending = false
            guard !state.phase.isEnding else { return false }
            state.status.systemAudioAccess = access
            guard case .success = result else {
                // A start that fails says nothing about what the tap hears, so no attempt may leave the flag set.
                state.isSystemHeard = false
                state.status.systemAudio = state.systemAudioActive ? .unavailable : .notUsed
                return false
            }
            // The tap opens unpaused. A pause or a switch to the room that came first still holds.
            if state.phase == .paused || !state.systemAudioActive {
                _ = enqueue(in: &state, isMicrophone: false) { [self, systemAudio] in
                    guard self.state.withLock({ $0.phase == .paused || !$0.systemAudioActive }) else { return }
                    try await Self.onDriverQueue { systemAudio.pause() }
                }
            }
            if access == .allowed { state.isSystemHeard = true }
            guard state.systemAudioActive else {
                state.status.systemAudio = .notUsed
                return true
            }
            if state.isSystemHeard {
                state.status.systemAudio = .joined
                return true
            }
            // Open, and only zeros can be expected from it until macOS lets it hear.
            guard access == .refused, !isOpen else { return nil }
            state.status.systemAudio = .unavailable
            return false
        }
        if case .failure(let error) = result {
            logger.error("system audio did not start: \(ContentPrivacy.shared.logDescription(error), privacy: .public)")
        } else {
            logger.notice("system audio started joined=\(String(describing: joined), privacy: .public) access=\(String(describing: access), privacy: .public)")
        }
        publishStatus()
        return joined
    }

    private func readAccess() async -> SystemAudioAccess {
        (try? await Self.onDriverQueue { [systemAudio] in systemAudio.access }) ?? .unknown
    }

    /// Asks for the call tap again after it was refused or stayed silent, while the microphone goes on.
    func retrySystemAudio() {
        guard state.withLock({ state in
            state.phase.isRecording && state.systemAudioActive
                && (state.status.systemAudio == .unavailable || state.status.systemAudio == .silent)
        }) else { return }
        Task { _ = await openSystemAudio(within: Self.systemAudioGrace) }
    }

    /// One light clock for everything a capture waits for. It ends with the wait.
    private func watch() {
        let isNew = state.withLock { state -> Bool in
            guard !state.isWatching, !state.phase.isEnding else { return false }
            state.isWatching = true
            return true
        }
        if isNew { scheduleWatch(after: Self.watchInterval) }
    }

    private func scheduleWatch(after interval: TimeInterval) {
        DispatchQueue.global().asyncAfter(deadline: .now() + interval) { [weak self] in
            self?.watchWait(elapsed: interval)
        }
    }

    private func watchWait(elapsed: TimeInterval) {
        let open = isQuestionOpen()
        let access = state.withLock({ $0.isJudgingTap }) ? systemAudio.access : .unknown
        let (next, expired, reopens) = state.withLock { state -> (TimeInterval?, Bool, Bool) in
            let startWaits = state.waiter != nil
            guard !state.phase.isEnding, startWaits || state.systemStartPending || state.isJudgingTap else {
                state.isWatching = false
                state.status.isQuestionOpen = false
                return (nil, false, false)
            }
            state.status.isQuestionOpen = open
            if open, state.systemStartPending { state.questionDuringSystemStart = true }
            // Counted in ticks, so a Mac too busy to run this clock does not lose the start either.
            if startWaits, !open { state.startBudget -= elapsed }
            let reopens = !open && Self.judgeTap(&state, access: access, elapsed: elapsed, quietLimit: quietLimit)
            return (startWaits ? Self.watchInterval : 1, startWaits && state.startBudget <= 0, reopens)
        }
        publishStatus()
        // The tap was opened before the answer, so it may stay deaf. A new one hears.
        if reopens { Task { _ = await openSystemAudio(within: Self.systemAudioGrace) } }
        if expired {
            logger.error("start timed out system_audio=\(String(describing: self.status.systemAudio), privacy: .public)")
            _ = requestStop(error: StartError.timedOut)
        } else if let next {
            scheduleWatch(after: next)
        }
    }

    /// Decides about an open tap that gave no sound yet. True when it has to be opened again.
    private static func judgeTap(_ state: inout State, access: SystemAudioAccess, elapsed: TimeInterval,
                                 quietLimit: TimeInterval) -> Bool {
        guard state.isJudgingTap else { return false }
        state.status.systemAudioAccess = access
        switch access {
        case .allowed: return true
        case .refused: state.status.systemAudio = .unavailable
        case .unknown:
            if state.phase == .capturing { state.quietFor += elapsed }
            if state.quietFor >= quietLimit { state.status.systemAudio = .silent }
        }
        return false
    }

    /// Reads the status on its queue, so the last call always carries the newest one.
    private func publishStatus() {
        statusQueue.async { [weak self] in
            guard let self else { return }
            let status = self.status
            guard status != publishedStatus else { return }
            publishedStatus = status
            onStatusChanged?(status)
        }
    }

    /// The task's value, or nil at the limit. The task runs on either way.
    private static func value<T: Sendable>(of task: Task<T, Never>, within limit: TimeInterval) async -> T? {
        let waiter = OSAllocatedUnfairLock<CheckedContinuation<T?, Never>?>(initialState: nil)
        return await withCheckedContinuation { continuation in
            waiter.withLock { $0 = continuation }
            let finish: @Sendable (T?) -> Void = { value in
                waiter.withLock { waiting in
                    defer { waiting = nil }
                    return waiting
                }?.resume(returning: value)
            }
            Task { finish(await task.value) }
            DispatchQueue.global().asyncAfter(deadline: .now() + limit) { finish(nil) }
        }
    }

    /// Turns the call tap on or off inside a live capture. The tap keeps its
    /// device and file: a pause stops delivery from that buffer on, so no audio
    /// is lost at the boundary and the same system track spans the meeting. A
    /// meeting that started in person opens the tap here for the first time.
    /// Returns false when the phase or the tap cannot take the change.
    @discardableResult
    func setSystemAudioActive(_ active: Bool) async -> Bool {
        let isTapOpen = systemAudio.isRecording
        let accepted = state.withLock { state -> Bool in
            guard state.phase == .capturing || state.phase == .paused,
                  state.systemAudioActive != active else { return false }
            state.systemAudioActive = active
            let isJoined = isTapOpen && state.isSystemHeard && !state.systemStartPending
            state.status.systemAudio = !active ? .notUsed : (isJoined ? .joined : .starting)
            state.quietFor = 0
            return true
        }
        guard accepted else { return false }
        publishStatus()
        if !active {
            _ = try? await Self.onDriverQueue { [systemAudio] in systemAudio.pause() }
            return true
        }
        watch()
        if !systemAudio.isRecording, !state.withLock({ $0.systemStartPending }) {
            if await openSystemAudio(within: Self.systemAudioGrace) == false {
                state.withLock {
                    $0.systemAudioActive = false
                    $0.status.systemAudio = .notUsed
                }
                publishStatus()
                _ = try? await Self.onDriverQueue { [self] in closeTap() }
                return false
            }
        }
        // A mode change while the meeting is paused must not record the call.
        if state.withLock({ $0.phase == .paused }) {
            _ = try? await Self.onDriverQueue { [systemAudio] in systemAudio.pause() }
        } else {
            _ = try? await Self.onDriverQueue { [systemAudio] in systemAudio.resume() }
        }
        return true
    }

    var isSystemAudioActive: Bool { state.withLock { $0.systemAudioActive } }

    /// Registration and shutdown snapshot are atomic. No native call runs under
    /// the state lock, and a late stage cannot register after cancellation.
    private func performMicrophoneStart(_ operation: @escaping () throws -> Void) async throws {
        let task = state.withLock { state in
            enqueue(in: &state, isMicrophone: true) { try await Self.onDriverQueue(operation) }
        }
        guard let task else { throw CancellationError() }
        try await task.value
    }

    private func enqueue(in state: inout State, isMicrophone: Bool,
                         operation: @escaping () async throws -> Void) -> Task<Void, Error>? {
        guard !state.phase.isEnding else { return nil }
        let previous = isMicrophone ? state.microphoneOperation : state.systemOperation
        // A failed step ends the first start. After that each operation stands alone, so call audio
        // that could not start once can still start later.
        let isFirstStart = state.phase == .preparing
        let task = Task.detached {
            do { try await previous?.value } catch where !isFirstStart {}
            try await operation()
        }
        if isMicrophone { state.microphoneOperation = task } else { state.systemOperation = task }
        return task
    }

    @discardableResult
    func setPaused(_ paused: Bool, boundary: (() -> Void)? = nil) -> Bool {
        state.withLock { state in
            guard state.phase == (paused ? .capturing : .paused) else { return false }
            if !paused { state.microphoneIntervalStart = microphoneClock() }
            state.phase = paused ? .paused : .capturing
            if boundary != nil { state.pendingMicrophoneBoundaries += 1 }
            // Register under the phase lock: Stop and rapid Resume must observe
            // this operation, not slip between the phase change and its fence.
            _ = enqueue(in: &state, isMicrophone: true) { [self, microphone] in
                try await Self.onDriverQueue {
                    if paused { microphone.pause() }
                    if let boundary {
                        if paused { microphone.drainAcceptedAudio() }
                        if self.state.withLock({ !$0.microphoneDeliveryClosed }) { boundary() }
                        self.state.withLock {
                            $0.pendingMicrophoneBoundaries -= 1
                            if !paused, $0.pendingMicrophoneBoundaries == 0, $0.phase == .capturing {
                                $0.microphoneIntervalStart = self.microphoneClock()
                            }
                        }
                    }
                    if !paused { microphone.resume() }
                }
            }
            _ = enqueue(in: &state, isMicrophone: false) { [systemAudio] in
                let systemAudioActive = self.state.withLock { $0.systemAudioActive }
                try await Self.onDriverQueue {
                    // An in-person stretch keeps the tap quiet across a Pause.
                    guard systemAudioActive else { return }
                    if paused { systemAudio.pause() } else { systemAudio.resume() }
                }
            }
            return true
        }
    }

    private func takeWaiter() -> CheckedContinuation<Void, Error>? {
        state.withLock { state in
            defer { state.waiter = nil }
            return state.waiter
        }
    }

    @discardableResult
    func requestStop(error: Error = CancellationError()) -> Task<MeetingCaptureShutdown.Result, Never> {
        let shutdown = state.withLock { state in
            if let shutdown = state.shutdown { return shutdown }
            if state.phase.acceptsSamples, !state.microphoneDeliveryClosed, state.pendingMicrophoneBoundaries == 0 {
                // Freeze once, before invalidating producers. This is capture
                // time, not the later time at which a driver finishes stopping.
                let end = max(state.microphoneIntervalStart, microphoneClock())
                state.nativeStopDrainRange = state.microphoneIntervalStart..<end
            }
            state.drainsMicrophoneOnStop = state.phase.acceptsSamples && state.pendingMicrophoneBoundaries == 0
            state.phase = .stopping
            let micStart = state.microphoneOperation
            let systemStart = state.systemOperation
            let task = Task { [self, microphone, systemAudio] in
                let result = await MeetingCaptureShutdown.stop(
                    microphone: {
                        _ = try? await micStart?.value
                        return try? await Self.onDriverQueue {
                            let url = microphone.stop()
                            microphone.waitForQuiescence()
                            return url
                        }
                    },
                    systemAudio: { [self] in
                        guard let systemStart else {
                            return try? await Self.onDriverQueue { [self] in closeTap() }
                        }
                        let answered = Task { _ = await systemStart.result }
                        if await Self.value(of: answered, within: Self.systemAudioGrace) == nil,
                           self.state.withLock({ $0.systemStartPending }) {
                            // The tap never opened, so it holds no audio and must not hold the next
                            // recording. It closes itself when macOS lets go of it.
                            Task.detached {
                                await answered.value
                                let late = try? await Self.onDriverQueue { systemAudio.stop() }
                                if let late { try? FileManager.default.removeItem(at: late) }
                            }
                            return nil
                        }
                        await answered.value
                        return try? await Self.onDriverQueue { [self] in closeTap() }
                    },
                    onQuiesced: { [self] in
                        self.state.withLock { $0.phase = .stopped }
                        onQuiesced()
                    }
                )
                return result
            }
            state.shutdown = task
            return task
        }
        // Invalidation is a nonblocking state change. It disqualifies queued
        // microphone replacements immediately, even while native start waits.
        microphone.invalidateForTeardown()
        takeWaiter()?.resume(throwing: error)
        return shutdown
    }

    func stop() async -> MeetingCaptureShutdown.Result { await requestStop().value }

    /// Synchronous HAL calls must not occupy MainActor or a cooperative executor.
    static func onDriverQueue<T>(_ operation: @escaping () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(with: Result { try operation() })
            }
        }
    }
}
