// ───────────────────────────────────────────────────────────────
// MODULE: Streaming Dictation Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import TranscriberCore
import Foundation
import CoreAudio
import os

/// Merges real-time mic recording with Nemotron 3.5 chunk-by-chunk transcription.
/// Text appears at the cursor as the user speaks.
///
/// Usage:
///   let controller = StreamingDictationController(transcriber: nemotron)
///   controller.onPartialText = { fullText in /* paste delta */ }
///   controller.start()
///   // ... user speaks ...
///   controller.stop { finalText in /* persist final text */ }
@available(macOS 15, *)
protocol NemotronStreamingTranscribing: AnyObject {
    func makeStreamState() async throws -> RNNTStreamState
    func transcribeChunk(
        samples: [Float],
        state: inout RNNTStreamState
    ) async throws -> String
}

/// Finish came while the model was still away, so the recording has no complete text.
enum StreamingDictationStopError: LocalizedError {
    case modelNotReady

    var errorDescription: String? { "The speech model was not ready when the dictation ended." }
}

@available(macOS 15, *)
final class StreamingDictationController {
    private enum DrainResult {
        case finished
        case waitingForStreamState
    }

    private enum StopSetup {
        case start(UUID)
        case attached
        case immediate(String)
    }

    /// Called with the full accumulated transcript so far (on a background thread).
    var onPartialText: ((String) -> Void)?
    var onFailure: ((Error) -> Void)?
    /// Comes when something was recorded and not all of it became text: right before `onFailure` while
    /// the person speaks, or right before the stop completions. The receiver owns the file.
    var onInterruptedTake: ((DictationInterruptedTake) -> Void)?

    private let transcriber: NemotronStreamingTranscribing
    private let recorder: StreamingDictationRecording
    private var streamState: RNNTStreamState?
    private let streamLock = OSAllocatedUnfairLock()
    private var sampleBuffer: [Float] = []
    private let bufferLock = OSAllocatedUnfairLock()
    private var chunkQueue: [[Float]] = []
    private let queueLock = OSAllocatedUnfairLock()
    private var isDraining = false
    private let drainLock = OSAllocatedUnfairLock()
    private struct StopState {
        let sessionID: UUID
        var completions: [(String) -> Void]
    }
    private var stopState: StopState?
    private let stopLock = OSAllocatedUnfairLock()
    private var fullTranscript = ""
    private var isActive = false
    /// When the running take got its first audio. Guarded by bufferLock.
    private var firstAudioAt: Date?
    private struct StoppedTake {
        let sessionID: UUID
        let wavURL: URL
        let startedAt: Date?
    }
    /// The recording of a take that Finish closed, until its text is complete. Guarded by bufferLock.
    private var stoppedTake: StoppedTake?
    /// The model failure that came after Finish. Guarded by bufferLock.
    private var stopFailure: Error?
    private let privacy: ContentPrivacy.Session
    private var activeSessionID: UUID?
    private var stoppingSessionID: UUID?
    /// Capture delivery closes when recorder.stop() returns, before the longer
    /// ASR drain. A stopped session must not accept stale recorder callbacks.
    private var drainingRecorderSessionID: UUID?
    private var streamStateTask: Task<Void, Never>?
    // 35840 for Nemotron 3.5's 2240ms tier
    private let chunkSamples: Int
    private let stopStreamStateTimeout: TimeInterval

    init(
        transcriber: NemotronStreamingTranscribing,
        preferredInputDeviceID: AudioObjectID? = nil,
        recorder: StreamingDictationRecording = FallbackStreamingDictationRecorder(
            primary: AudioQueueInputRecorder(directoryName: "transcriber-native-dictation-streaming"),
            fallback: StreamingMicRecorder(directoryName: "transcriber-native-dictation-streaming")
        ),
        stopStreamStateTimeout: TimeInterval = 1.0,
        chunkSamples: Int = 8960,
        privacy: ContentPrivacy.Session = ContentPrivacy.shared.capture()
    ) {
        precondition(chunkSamples > 0, "StreamingDictationController chunkSamples must be positive")
        self.transcriber = transcriber
        self.recorder = recorder
        self.stopStreamStateTimeout = stopStreamStateTimeout
        self.chunkSamples = chunkSamples
        self.privacy = privacy
        recorder.preferredInputDeviceID = preferredInputDeviceID
    }

    /// Pre-warm the ANE so first real chunk is fast. Call this early (e.g., on backend select).
    func warmup() {
        Task {
            do {
                var state = try await transcriber.makeStreamState()
                fputs("[streaming-dictation] warming up ANE...\n", stderr)
                let silence = [Float](repeating: 0, count: chunkSamples)
                _ = try? await transcriber.transcribeChunk(samples: silence, state: &state)
                fputs("[streaming-dictation] warmup done\n", stderr)
            } catch {
                fputs("[streaming-dictation] warmup failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            }
        }
    }

    @discardableResult
    func start() -> Bool {
        guard stopLock.withLock({ stopState == nil }),
              bufferLock.withLock({ stoppingSessionID == nil })
        else { return false }
        let sessionID = UUID()
        let didStartSession = bufferLock.withLock { () -> Bool in
            guard !isActive else { return false }
            isActive = true
            activeSessionID = sessionID
            firstAudioAt = nil
            stopFailure = nil
            sampleBuffer.removeAll()
            return true
        }
        guard didStartSession else { return true }
        streamLock.withLock {
            fullTranscript = ""
            streamState = nil
        }
        queueLock.withLock {
            chunkQueue.removeAll()
        }
        drainLock.withLock {
            isDraining = false
        }

        // Start mic IMMEDIATELY — don't block on state init or warmup
        recorder.onAudioBuffer = { [weak self] samples in
            self?.handleAudioBuffer(samples, sessionID: sessionID)
        }
        recorder.onRecordingFailed = { [weak self] error in
            self?.failActiveSession(sessionID: sessionID, error: error)
        }
        do {
            try recorder.prepare()
            try recorder.start()
            fputs("[streaming-dictation] mic started\n", stderr)
        } catch {
            fputs("[streaming-dictation] mic start failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            resetActiveSession(cancelRecorder: true, sessionID: sessionID)
            return false
        }

        // Init stream state in background — audio buffers queue while this runs
        let transcriber = self.transcriber
        let initializationTask = Task { [weak self] in
            do {
                let state = try await transcriber.makeStreamState()
                guard let self, self.isCurrentSession(sessionID) else { return }
                self.streamLock.withLock {
                    self.streamState = state
                }
                fputs("[streaming-dictation] stream state ready, draining queued chunks\n", stderr)
                startDrainIfNeeded(sessionID: sessionID)
            } catch {
                guard let self, self.isCurrentSession(sessionID) else { return }
                fputs("[streaming-dictation] failed to create stream state: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
                self.failActiveSession(sessionID: sessionID, error: error)
            }
        }
        streamStateTask = initializationTask
        return true
    }

    /// Stop recording and finish queued audio off the caller's thread.
    func stop(completion: @escaping (String) -> Void) {
        let setup = stopLock.withLock { () -> StopSetup in
            let sessionIDs = bufferLock.withLock {
                (active: activeSessionID, stopping: stoppingSessionID)
            }
            if let activeSessionID = sessionIDs.active {
                if var stopState {
                    guard stopState.sessionID == activeSessionID else {
                        return .immediate(currentTranscript())
                    }
                    stopState.completions.append(completion)
                    self.stopState = stopState
                    return .attached
                }
                stopState = StopState(sessionID: activeSessionID, completions: [completion])
                bufferLock.withLock {
                    isActive = false
                    self.activeSessionID = nil
                    stoppingSessionID = activeSessionID
                    drainingRecorderSessionID = activeSessionID
                }
                return .start(activeSessionID)
            }
            if let stoppingSessionID = sessionIDs.stopping {
                guard var stopState, stopState.sessionID == stoppingSessionID else {
                    return .immediate(currentTranscript())
                }
                stopState.completions.append(completion)
                self.stopState = stopState
                return .attached
            }
            return .immediate(currentTranscript())
        }

        let sessionID: UUID
        switch setup {
        case .start(let id):
            sessionID = id
        case .attached:
            return
        case .immediate(let transcript):
            completion(transcript)
            return
        }

        // The file is all that is left of the take when the model cannot finish it.
        if let wavURL = recorder.stop() {
            bufferLock.withLock {
                stoppedTake = StoppedTake(sessionID: sessionID, wavURL: wavURL, startedAt: firstAudioAt)
            }
        }
        recorder.onAudioBuffer = nil
        recorder.onRecordingFailed = nil

        // Collect remaining buffered samples
        let remaining: [Float] = bufferLock.withLock {
            drainingRecorderSessionID = nil
            let samples = sampleBuffer
            sampleBuffer.removeAll()
            return samples
        }

        if !remaining.isEmpty {
            var padded = remaining
            if padded.count < chunkSamples {
                padded.append(contentsOf: [Float](repeating: 0, count: chunkSamples - padded.count))
            }
            let finalChunk = padded
            queueLock.withLock {
                chunkQueue.append(finalChunk)
            }
        }

        startDrainIfNeeded(sessionID: sessionID)
        let initializationTask = streamStateTask
        Task {
            let streamStateReady = await self.waitForStreamStateInitialization(
                initializationTask,
                sessionID: sessionID,
                timeout: self.stopStreamStateTimeout
            )
            if self.isCurrentSession(sessionID), streamStateReady || self.hasStreamState() {
                self.startDrainIfNeeded(sessionID: sessionID)
                await self.waitForDrain(sessionID: sessionID)
            }
            // A failed prediction clears the state, so a state with an empty queue means that every
            // chunk became text.
            let isComplete = self.isCurrentSession(sessionID) && self.hasStreamState()
                && self.queueLock.withLock { self.chunkQueue.isEmpty }
            let transcript = self.finishStoppedSession(sessionID: sessionID)
            self.releaseStoppedTake(sessionID: sessionID, transcript: transcript, isComplete: isComplete)
            self.completeStop(sessionID: sessionID, with: transcript)
        }
    }

    func cancel() {
        resetActiveSession(cancelRecorder: true)
    }

    func currentPower() -> Float {
        recorder.currentPower()
    }

    /// Deletes the recording once its text is complete, and hands it over otherwise. Nothing is left
    /// here after a cancel.
    private func releaseStoppedTake(sessionID: UUID, transcript: String, isComplete: Bool) {
        let (take, failure) = bufferLock.withLock { () -> (StoppedTake?, Error?) in
            guard let take = stoppedTake, take.sessionID == sessionID else { return (nil, nil) }
            stoppedTake = nil
            return (take, stopFailure)
        }
        guard let take else { return }
        guard !isComplete, let startedAt = take.startedAt, let onInterruptedTake else {
            try? FileManager.default.removeItem(at: take.wavURL)
            return
        }
        onInterruptedTake(.init(wavURL: take.wavURL, startedAt: startedAt, privacy: privacy,
                                error: failure ?? StreamingDictationStopError.modelNotReady,
                                partialTranscript: transcript.allSatisfy(\.isWhitespace) ? nil : transcript))
    }

    private func failActiveSession(sessionID: UUID, error: Error) {
        guard isActiveSession(sessionID) else {
            // After Finish the stop task ends the take. It needs only the reason.
            bufferLock.withLock {
                if stoppingSessionID == sessionID { stopFailure = error }
            }
            return
        }
        let startedAt = bufferLock.withLock { firstAudioAt }
        resetActiveSession(cancelRecorder: false, sessionID: sessionID)
        // Stop hands over what was said, also the part that has no text yet. Cancel then releases the
        // recorder, and is all that is left to do when nothing was recorded.
        if let startedAt, let wavURL = recorder.stop() {
            let text = currentTranscript()
            if let onInterruptedTake {
                onInterruptedTake(.init(wavURL: wavURL, startedAt: startedAt, privacy: privacy, error: error,
                                        partialTranscript: text.allSatisfy(\.isWhitespace) ? nil : text))
            } else {
                try? FileManager.default.removeItem(at: wavURL)
            }
        }
        recorder.cancel()
        onFailure?(error)
    }

    private func resetActiveSession(cancelRecorder: Bool, sessionID expectedSessionID: UUID? = nil) {
        let (completionSessionID, discardedTake) = bufferLock.withLock { () -> (UUID?, StoppedTake?) in
            let sessionID = expectedSessionID ?? activeSessionID ?? stoppingSessionID
            isActive = false
            activeSessionID = nil
            stoppingSessionID = nil
            drainingRecorderSessionID = nil
            sampleBuffer.removeAll()
            // Only a cancel throws a finished recording away. A failure leaves it to the stop task.
            let take = cancelRecorder ? stoppedTake : nil
            if cancelRecorder { stoppedTake = nil }
            return (sessionID, take)
        }
        if let discardedTake {
            try? FileManager.default.removeItem(at: discardedTake.wavURL)
        }
        streamStateTask?.cancel()
        streamStateTask = nil
        if let completionSessionID {
            completeStop(sessionID: completionSessionID, with: currentTranscript())
        }
        if cancelRecorder {
            recorder.cancel()
        }
        recorder.onAudioBuffer = nil
        recorder.onRecordingFailed = nil
        queueLock.withLock {
            chunkQueue.removeAll()
        }
        drainLock.withLock {
            isDraining = false
        }
        streamLock.withLock {
            streamState = nil
        }
    }

    private func completeStop(sessionID: UUID, with transcript: String) {
        let completions: [(String) -> Void] = stopLock.withLock {
            guard let state = stopState else { return [] }
            if state.sessionID != sessionID {
                return []
            }
            stopState = nil
            let completions = state.completions
            return completions
        }
        for completion in completions {
            completion(transcript)
        }
    }

    // MARK: - 1. AUDIO BUFFER HANDLING

    /// Called synchronously by the recorder's delivery worker, including its
    /// stop-time drain of buffers accepted before capture closed.
    private func handleAudioBuffer(_ samples: [Float], sessionID expectedSessionID: UUID) {
        let capture = bufferLock.withLock { () -> (sessionID: UUID?, chunks: [[Float]]) in
            let acceptsLive = isActive && activeSessionID == expectedSessionID
            let acceptsTail = stoppingSessionID == expectedSessionID
                && drainingRecorderSessionID == expectedSessionID
            guard acceptsLive || acceptsTail else { return (nil, []) }
            if firstAudioAt == nil { firstAudioAt = Date() }
            var chunks: [[Float]] = []
            sampleBuffer.append(contentsOf: samples)
            while sampleBuffer.count >= chunkSamples {
                chunks.append(Array(sampleBuffer.prefix(chunkSamples)))
                sampleBuffer.removeFirst(chunkSamples)
            }
            return (expectedSessionID, chunks)
        }

        if !capture.chunks.isEmpty {
            queueLock.withLock {
                chunkQueue.append(contentsOf: capture.chunks)
            }
            // Kick off serial processing if not already running
            guard let sessionID = capture.sessionID else { return }
            startDrainIfNeeded(sessionID: sessionID)
        }
    }

    private func startDrainIfNeeded(sessionID: UUID) {
        guard isCurrentSession(sessionID) else { return }
        guard hasStreamState() else { return }
        let shouldStart = drainLock.withLock {
            if isDraining { return false }
            isDraining = true
            return true
        }
        guard shouldStart else { return }
        Task { [weak self] in
            let result = await self?.drainQueue(sessionID: sessionID)
            switch result {
            case .finished:
                self?.markDrainFinished(sessionID: sessionID)
            case .waitingForStreamState:
                self?.markDrainPausedForStreamState(sessionID: sessionID)
            case .none:
                break
            }
        }
    }

    private func markDrainFinished(sessionID: UUID) {
        let shouldContinue = hasStreamState() && queueLock.withLock { !chunkQueue.isEmpty }
        drainLock.withLock {
            isDraining = false
        }
        if shouldContinue {
            startDrainIfNeeded(sessionID: sessionID)
        }
    }

    private func markDrainPausedForStreamState(sessionID: UUID) {
        let shouldContinue = hasStreamState() && queueLock.withLock { !chunkQueue.isEmpty }
        drainLock.withLock {
            isDraining = false
        }
        if shouldContinue {
            startDrainIfNeeded(sessionID: sessionID)
        }
    }

    private func isCurrentSession(_ sessionID: UUID) -> Bool {
        bufferLock.withLock {
            activeSessionID == sessionID || stoppingSessionID == sessionID
        }
    }

    private func isActiveSession(_ sessionID: UUID) -> Bool {
        bufferLock.withLock {
            activeSessionID == sessionID
        }
    }

    private func waitForDrain(sessionID: UUID) async {
        while isCurrentSession(sessionID) {
            let currentlyDraining = drainLock.withLock { isDraining }
            // A failed prediction clears stream state before its drain unwinds.
            // Its queued tail cannot run, but must not keep Finish pending forever.
            if !currentlyDraining && (!hasStreamState() || queueLock.withLock { chunkQueue.isEmpty }) { return }
            // The last chunk can arrive just as a drain ends, which then does not see it.
            startDrainIfNeeded(sessionID: sessionID)
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
    }

    private func waitForStreamStateInitialization(
        _ task: Task<Void, Never>?,
        sessionID: UUID,
        timeout: TimeInterval
    ) async -> Bool {
        guard let task else { return true }
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            guard isCurrentSession(sessionID) else { return false }
            if hasStreamState() { return true }
            if streamStateTask == nil { return true }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        task.cancel()
        if isCurrentSession(sessionID), !hasStreamState() {
            fputs("[streaming-dictation] stream state init timed out during stop\n", stderr)
        }
        return false
    }

    private func finishStoppedSession(sessionID: UUID) -> String {
        let didFinishCurrentSession = bufferLock.withLock { () -> Bool in
            guard activeSessionID == sessionID || stoppingSessionID == sessionID else { return false }
            if activeSessionID == sessionID {
                activeSessionID = nil
                isActive = false
            }
            if stoppingSessionID == sessionID {
                stoppingSessionID = nil
            }
            return true
        }
        guard didFinishCurrentSession else { return currentTranscript() }
        streamStateTask = nil
        queueLock.withLock {
            chunkQueue.removeAll()
        }
        drainLock.withLock {
            isDraining = false
        }
        let transcript = streamLock.withLock { () -> String in
            streamState = nil
            return fullTranscript
        }
        fputs("[streaming-dictation] stopped, transcript (\(transcript.count) chars)\n", stderr)
        return transcript
    }

    private func currentTranscript() -> String {
        streamLock.withLock { fullTranscript }
    }

    private func hasStreamState() -> Bool {
        streamLock.withLock { streamState != nil }
    }

    /// Process all queued chunks serially, one at a time.
    private func drainQueue(sessionID: UUID) async -> DrainResult {
        while true {
            guard isCurrentSession(sessionID) else { return .finished }
            let chunk: [Float]? = queueLock.withLock {
                chunkQueue.isEmpty ? nil : chunkQueue.removeFirst()
            }
            guard let chunk else { return .finished }

            guard var state = streamLock.withLock({ streamState }) else {
                guard isCurrentSession(sessionID) else { return .finished }
                queueLock.withLock {
                    chunkQueue.insert(chunk, at: 0)
                }
                return .waitingForStreamState
            }

            let start = CFAbsoluteTimeGetCurrent()
            do {
                let newText = try await transcriber.transcribeChunk(samples: chunk, state: &state)
                guard isCurrentSession(sessionID) else { return .finished }
                let elapsed = CFAbsoluteTimeGetCurrent() - start

                let updatedState = state
                let transcript = streamLock.withLock { () -> String? in
                    streamState = updatedState
                    guard !newText.isEmpty else { return nil }
                    fullTranscript += newText
                    return fullTranscript
                }
                if !newText.isEmpty {
                    fputs("[streaming-dictation] chunk → \"\(newText.count) characters\" (\(String(format: "%.0f", elapsed * 1000))ms)\n", stderr)
                    if let transcript {
                        onPartialText?(transcript)
                    }
                } else {
                    fputs("[streaming-dictation] chunk → (silence) (\(String(format: "%.0f", elapsed * 1000))ms)\n", stderr)
                }
            } catch {
                fputs("[streaming-dictation] chunk error: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
                guard isCurrentSession(sessionID) else { return .finished }
                streamLock.withLock {
                    streamState = nil
                }
                failActiveSession(sessionID: sessionID, error: error)
                return .finished
            }
        }
    }
}
