// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Monitor
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import CoreAudio
import Foundation
import os

// MARK: - 2. MEETING MONITOR
@MainActor
final class MeetingMonitor {
    var calendarEventProvider: (() -> CalendarEventContext?)?
    var detectionEnabledProvider: (() -> Bool)?
    var recordingLifecycleProvider: (() -> MeetingRecordingLifecycleSnapshot)?
    var selfAudioActivityActiveProvider: (() -> Bool)?
    var isCalendarNotificationVisibleProvider: (() -> Bool)?
    var promptVisibilityProvider: (() -> MeetingPromptVisibility)?
    var mutedDetectionBundleIDsProvider: (() -> Set<String>)?
    var onActivityCandidateChanged: ((MeetingCandidate?) -> Void)?
    var onPromptCandidateChanged: ((MeetingCandidate?) -> Void)?
    var onCallEndDecided: ((MeetingCallEndDecision, MeetingEndRule, MeetingEndSignals) -> Void)?
    var onCallEndAlive: (() -> Void)?
    var onNextCallCandidate: ((MeetingCandidate, TimeInterval?) -> Void)?
    /// Called each time detection is told until when it rests.
    var onRestChanged: ((Date) -> Void)?
    /// Until when detection rests, once it was told.
    private(set) var restsUntil: Date? {
        didSet { if let restsUntil { onRestChanged?(restsUntil) } }
    }
    /// The end of the rest after a discard. The capture ends later than the discard, and a dictation may
    /// follow, so neither makes that rest shorter. The next recording ends it.
    private var discardRestEnd: Date?

    /// How long detection rests after a recording or a dictation.
    nonisolated static let cooldown: TimeInterval = 15

    private lazy var detectionService = MeetingDetectionService(
        contextProvider: { [weak self] now in
            self?.makeEvaluationContext(now: now) ?? .disabled
        },
        activityHandler: { [weak self] candidate in
            self?.onActivityCandidateChanged?(candidate)
        },
        promptHandler: { [weak self] update in
            self?.handlePromptUpdate(update)
        },
        endDecisionHandler: { [weak self] decision, rule, signals in
            self?.onCallEndDecided?(decision, rule, signals)
        },
        nextCallHandler: { [weak self] candidate, gap in
            self?.onNextCallCandidate?(candidate, gap)
        },
        callEndAliveHandler: { [weak self] in
            self?.onCallEndAlive?()
        }
    )

    private let cameraMonitor = CameraActivityMonitor()
    private let sensorAttributionMonitor = ControlCenterSensorAttributionMonitor()
    private let runningApplicationStore = RunningApplicationStore()

    private let microphoneMonitor = MicrophoneActivityMonitor()
    private var lifecycleGeneration = 0
    private var isStarted = false

    func start() {
        guard !isStarted else { return }
        isStarted = true
        lifecycleGeneration += 1
        let generation = lifecycleGeneration
        microphoneMonitor.onActivityChanged = { [weak self] in
            self?.scheduleEvaluation(.micChanged)
        }
        microphoneMonitor.start()
        runningApplicationStore.onChanged = { [weak self] trigger in
            self?.scheduleEvaluation(trigger)
        }
        runningApplicationStore.start()

        cameraMonitor.onCameraStateChanged = { [weak self] _ in
            self?.scheduleEvaluation(.cameraChanged)
        }
        cameraMonitor.start()

        sensorAttributionMonitor.onAttributionsChanged = { [weak self] in
            DispatchQueue.main.async { self?.scheduleEvaluation(.sensorAttributionChanged) }
        }
        sensorAttributionMonitor.start()

        let monitoringMode = currentMonitoringMode()
        Task { [detectionService] in
            await detectionService.start(generation: generation, monitoringMode: monitoringMode)
        }
    }

    func stop() {
        guard isStarted else { return }
        isStarted = false
        lifecycleGeneration += 1
        let generation = lifecycleGeneration
        microphoneMonitor.stop()
        microphoneMonitor.onActivityChanged = nil
        runningApplicationStore.stop()
        runningApplicationStore.onChanged = nil
        cameraMonitor.stop()
        sensorAttributionMonitor.stop()
        Task { [detectionService] in
            await detectionService.stop(generation: generation)
        }
    }

    func refreshState(trigger: MeetingDetectionTrigger = .manualRefresh) {
        scheduleEvaluation(trigger)
    }

    func suppress(for duration: TimeInterval = 120) {
        restsUntil = Date().addingTimeInterval(duration)
        Task { [detectionService] in
            await detectionService.suppress(for: duration)
        }
    }

    func suppressWhileActive() {
        restsUntil = .distantFuture
        let monitoringMode = currentMonitoringMode()
        Task { [detectionService] in
            await detectionService.suppressWhileActive(monitoringMode: monitoringMode)
        }
    }

    /// Looks again after the usual rest, or once the rest after a discard is over.
    func resumeAfterCooldown() {
        let end = max(Date().addingTimeInterval(Self.cooldown), discardRestEnd ?? .distantPast)
        restsUntil = end
        let monitoringMode = currentMonitoringMode()
        Task { [detectionService] in
            await detectionService.resume(at: end, monitoringMode: monitoringMode)
        }
    }

    /// Re-arms detection after a deliberate discard, but keeps the prompt quiet for the rest of
    /// the call, so "Record this meeting?" does not return seconds after the person threw the
    /// recording away. The end of its capture and a dictation resume detection too, and keep to it.
    func resumeAfterDiscard(suppressingFor duration: TimeInterval) {
        discardRestEnd = Date().addingTimeInterval(duration)
        resumeAfterCooldown()
    }

    /// Ends the rest after a discard, for when another recording captures.
    func endDiscardRest() { discardRestEnd = nil }

    func markPromptShown(_ candidate: MeetingCandidate) {
        Task { [detectionService] in
            await detectionService.markPromptShown(candidate)
        }
    }

    func markPromptAutoDismissed(_ candidate: MeetingCandidate) {
        Task { [detectionService] in
            await detectionService.markPromptAutoDismissed(candidate)
        }
    }

    func markPromptUserDismissed(_ candidate: MeetingCandidate) {
        Task { [detectionService] in
            await detectionService.markPromptUserDismissed(candidate)
        }
    }

    func markPromptClosed(_ candidate: MeetingCandidate) {
        Task { [detectionService] in
            await detectionService.markPromptClosed(candidate)
        }
    }

    func markRecordingStarted(_ candidate: MeetingCandidate?) {
        let monitoringMode = currentMonitoringMode()
        Task { [detectionService] in
            await detectionService.markRecordingStarted(candidate, monitoringMode: monitoringMode)
        }
    }

    private func scheduleEvaluation(_ trigger: MeetingDetectionTrigger) {
        guard isStarted else { return }
        let monitoringMode = currentMonitoringMode()
        Task { [detectionService] in
            await detectionService.scheduleEvaluation(trigger, monitoringMode: monitoringMode)
        }
    }

    private func currentRecordingLifecycle() -> MeetingRecordingLifecycleSnapshot {
        recordingLifecycleProvider?() ?? .idle
    }

    private func currentMonitoringMode() -> MeetingMonitoringMode {
        MeetingMonitoringModePolicy.resolve(currentRecordingLifecycle())
    }

    private func handlePromptUpdate(_ update: MeetingPromptUpdate) {
        switch update {
        case .show(let candidate):
            onPromptCandidateChanged?(candidate)
        case .hide:
            onPromptCandidateChanged?(nil)
        }
    }

    private func makeEvaluationContext(now: Date) -> MeetingDetectionEvaluationContext {
        let runningApplicationState = runningApplicationStore.snapshot()
        let lifecycle = currentRecordingLifecycle()
        return MeetingDetectionEvaluationContext(
            deviceMicActive: microphoneMonitor.snapshot.isActive ?? false,
            cameraActive: cameraMonitor.isCameraActive,
            sensorAttributions: sensorAttributionMonitor.snapshot(),
            calendarEvent: calendarEventProvider?(),
            detectionEnabled: detectionEnabledProvider?() ?? true,
            isRecording: lifecycle.isRecording,
            isStartingRecording: lifecycle.isStarting,
            selfAudioActivityActive: selfAudioActivityActiveProvider?() ?? false,
            monitoringMode: MeetingMonitoringModePolicy.resolve(lifecycle),
            isCalendarNotificationVisible: isCalendarNotificationVisibleProvider?() ?? false,
            promptVisibility: promptVisibilityProvider?()
                ?? MeetingPromptVisibility(isVisible: false, currentPromptID: nil, shownAt: nil),
            mutedBundleIDs: mutedDetectionBundleIDsProvider?() ?? [],
            runningApps: runningApplicationState.runningApps,
            foregroundBundleID: runningApplicationState.foregroundBundleID,
            callEndGraceSeconds: lifecycle.callEndGraceSeconds,
            callEndClassOverride: lifecycle.callEndClassOverride,
            isPausedRecording: lifecycle.phase == .paused,
            callEndCountdownSeconds: lifecycle.callEndCountdownSeconds,
            callEndSilenceThresholdSeconds: lifecycle.callEndSilenceThresholdSeconds,
            callEndMergeFloorSeconds: lifecycle.callEndMergeFloorSeconds,
            callEndSplitThresholdSeconds: lifecycle.callEndSplitThresholdSeconds,
            meetingAutoStopEnabled: lifecycle.meetingAutoStopEnabled
        )
    }

    func keepRecordingAfterCallEnd(countdownSeconds: Int) {
        let service = detectionService
        let seconds = TimeInterval(max(1, countdownSeconds))
        Task { await service.keepRecordingAfterCallEnd(countdownSeconds: seconds) }
    }

    func isSourceInputRunning() async -> Bool {
        await detectionService.isSourceInputRunning()
    }

    /// A changed setting judges any waiting end evidence again.
    func rejudgeCallEnd() {
        let service = detectionService
        let monitoringMode = currentMonitoringMode()
        Task {
            await service.resetCallEndReportState()
            await service.scheduleEvaluation(.manualRefresh, monitoringMode: monitoringMode)
        }
    }


}

// MARK: - 3. MEETING PROMPT UPDATE
enum MeetingPromptUpdate {
    case show(MeetingCandidate)
    case hide
}

// MARK: - 4. MEETING DETECTION EVALUATION CONTEXT
struct MeetingDetectionEvaluationContext {
    let deviceMicActive: Bool
    let cameraActive: Bool
    let sensorAttributions: SensorAttributionSnapshot
    let calendarEvent: CalendarEventContext?
    let detectionEnabled: Bool
    let isRecording: Bool
    let isStartingRecording: Bool
    let selfAudioActivityActive: Bool
    let monitoringMode: MeetingMonitoringMode
    let isCalendarNotificationVisible: Bool
    let promptVisibility: MeetingPromptVisibility
    let mutedBundleIDs: Set<String>
    let runningApps: [RunningAppSnapshot]
    let foregroundBundleID: String?
    let callEndGraceSeconds: TimeInterval
    let callEndClassOverride: String
    let isPausedRecording: Bool
    let callEndCountdownSeconds: Int
    let callEndSilenceThresholdSeconds: TimeInterval
    let callEndMergeFloorSeconds: TimeInterval
    let callEndSplitThresholdSeconds: TimeInterval
    var meetingAutoStopEnabled: Bool = true

    static let disabled = MeetingDetectionEvaluationContext(
        deviceMicActive: false,
        cameraActive: false,
        sensorAttributions: .empty,
        calendarEvent: nil,
        detectionEnabled: false,
        isRecording: false,
        isStartingRecording: false,
        selfAudioActivityActive: false,
        monitoringMode: .discovery,
        isCalendarNotificationVisible: false,
        promptVisibility: MeetingPromptVisibility(isVisible: false, currentPromptID: nil, shownAt: nil),
        mutedBundleIDs: [],
        runningApps: [],
        foregroundBundleID: nil,
        callEndGraceSeconds: 3,
        callEndClassOverride: "",
        isPausedRecording: false,
        callEndCountdownSeconds: 10,
        callEndSilenceThresholdSeconds: 600,
        callEndMergeFloorSeconds: 10,
        callEndSplitThresholdSeconds: 60
    )
}

// MARK: - 5. MEETING MEDIA SIGNALS
struct MeetingMediaSignals: Equatable {
    let micActive: Bool
    let cameraActive: Bool
    let audioInputProcesses: [AudioProcessActivity]

    var hasMicOrCameraSignal: Bool {
        micActive || cameraActive
    }
}

// MARK: - 6. MEETING MEDIA SIGNAL FILTER
enum MeetingMediaSignalFilter {
    static func apply(
        deviceMicActive: Bool,
        cameraActive: Bool,
        audioInputProcesses: [AudioProcessActivity],
        sensorAttributions: SensorAttributionSnapshot,
        selfAudioActivityActive: Bool = false,
        selfBundleID: String
    ) -> MeetingMediaSignals {
        let externalAudioInputProcesses = audioInputProcesses.filter {
            !isSelfBundleID($0.bundleID, selfBundleID: selfBundleID)
        }
        let selfMicAttributed = audioInputProcesses.contains {
            isSelfBundleID($0.bundleID, selfBundleID: selfBundleID)
        } || sensorAttributions.micBundleIDs.contains {
            isSelfBundleID($0, selfBundleID: selfBundleID)
        } || selfAudioActivityActive
        let hasExternalMicAttribution = !externalAudioInputProcesses.isEmpty
            || sensorAttributions.micBundleIDs.contains {
                !isSelfBundleID($0, selfBundleID: selfBundleID)
            }
        let selfCameraAttributed = sensorAttributions.cameraBundleIDs.contains {
            isSelfBundleID($0, selfBundleID: selfBundleID)
        }
        let hasExternalCameraAttribution = sensorAttributions.cameraBundleIDs.contains {
            !isSelfBundleID($0, selfBundleID: selfBundleID)
        }

        // When Transcriber is the only mic/camera attribution, treat the signal as self-owned.
        // External attribution can lag, so this intentionally favors avoiding self-triggered detections.
        return MeetingMediaSignals(
            micActive: hasExternalMicAttribution || (deviceMicActive && !selfMicAttributed),
            cameraActive: hasExternalCameraAttribution || (cameraActive && !selfCameraAttributed),
            audioInputProcesses: externalAudioInputProcesses
        )
    }

    static func hasExternalSensorAttribution(
        _ sensorAttributions: SensorAttributionSnapshot,
        selfBundleID: String
    ) -> Bool {
        sensorAttributions.micBundleIDs.contains {
            !isSelfBundleID($0, selfBundleID: selfBundleID)
        } || sensorAttributions.cameraBundleIDs.contains {
            !isSelfBundleID($0, selfBundleID: selfBundleID)
        }
    }

    static func externalMicBundleIDs(
        _ sensorAttributions: SensorAttributionSnapshot,
        selfBundleID: String
    ) -> Set<String> {
        Set(sensorAttributions.micBundleIDs.filter {
            !isSelfBundleID($0, selfBundleID: selfBundleID)
        })
    }

    private static func isSelfBundleID(_ bundleID: String, selfBundleID: String) -> Bool {
        guard !selfBundleID.isEmpty else { return false }
        let normalizedBundleID = bundleID.lowercased()
        let normalizedSelfBundleID = selfBundleID.lowercased()
        return normalizedBundleID == normalizedSelfBundleID
            || normalizedBundleID.hasPrefix("\(normalizedSelfBundleID).")
    }
}

// MARK: - 7. MEETING DETECTION SERVICE
actor MeetingDetectionService {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingDetection")

    private let contextProvider: @MainActor (Date) -> MeetingDetectionEvaluationContext
    private let activityHandler: @MainActor (MeetingCandidate?) -> Void
    private let promptHandler: @MainActor (MeetingPromptUpdate) -> Void
    private let endDecisionHandler: @MainActor (MeetingCallEndDecision, MeetingEndRule, MeetingEndSignals) -> Void
    private let callEndAliveHandler: @MainActor () -> Void
    private let nextCallHandler: @MainActor (MeetingCandidate, TimeInterval?) -> Void
    private let resolver = MeetingCandidateResolver()
    private let mediaSessionTracker = MeetingMediaSessionTracker()
    private let signalCollector = MeetingSignalCollector()
    private let audioAttributionService: AudioAttributionService
    private let promptState = MeetingPromptStateMachine()
    private let refreshPolicy = MeetingSignalRefreshPolicy()
    private let endSignalReader: MeetingEndSignalReader
    private var silenceTracker = MeetingSilenceAutoStopTracker()
    private var endReportState = MeetingCallEndReportState()
    private var lastSourceInputRunning = false
    private var loggedSourceTracking = false
    private var lastSourceCandidateAt: Date?
    private var callSignalLogState = MeetingCallSignalLogState()
    /// The time an evaluation reads. A test sets it, so a quiet run passes its
    /// threshold without waiting for the wall clock.
    private var clock: @Sendable () -> Date = { Date() }

    private var fallbackEvaluationTask: Task<Void, Never>?
    private var debounceEvaluationTask: Task<Void, Never>?
    private var evaluationTask: Task<Void, Never>?
    private var scheduledTrigger: MeetingDetectionTrigger?
    private var pendingEvaluationTrigger: MeetingDetectionTrigger?
    private var globalSuppressUntil: Date?
    private var lastLoggedCandidateID: String?
    private var lastSuppressionLogKey: String?
    private var signalRefreshState = MeetingSignalRefreshState()
    private(set) var currentFallbackInterval: TimeInterval?
    private var resetTask: Task<Void, Never>?
    private var latestLifecycleGeneration = 0
    private var isStarted = false
    private var monitoringMode: MeetingMonitoringMode = .discovery

    init(
        contextProvider: @escaping @MainActor (Date) -> MeetingDetectionEvaluationContext,
        activityHandler: @escaping @MainActor (MeetingCandidate?) -> Void,
        promptHandler: @escaping @MainActor (MeetingPromptUpdate) -> Void,
        endDecisionHandler: @escaping @MainActor (MeetingCallEndDecision, MeetingEndRule, MeetingEndSignals) -> Void,
        nextCallHandler: @escaping @MainActor (MeetingCandidate, TimeInterval?) -> Void,
        audioAttributionService: AudioAttributionService = AudioAttributionService(),
        endSignalReader: MeetingEndSignalReader = MeetingEndSignalReader(),
        callEndAliveHandler: @escaping @MainActor () -> Void = {}
    ) {
        self.contextProvider = contextProvider
        self.activityHandler = activityHandler
        self.promptHandler = promptHandler
        self.endDecisionHandler = endDecisionHandler
        self.nextCallHandler = nextCallHandler
        self.audioAttributionService = audioAttributionService
        self.endSignalReader = endSignalReader
        self.callEndAliveHandler = callEndAliveHandler
    }

    func start(generation: Int, monitoringMode: MeetingMonitoringMode) async {
        // Wait for every cleanup a stop still owes. A stop that lands during
        // the wait chains a newer cleanup behind the one awaited, so the loop
        // re-reads the chain head until it stops advancing. The head is never
        // cleared here, so every later start waits for the same resets.
        while let pending = resetTask {
            await pending.value
            if pending == resetTask { break }
        }
        guard generation >= latestLifecycleGeneration else { return }
        latestLifecycleGeneration = generation
        isStarted = true
        self.monitoringMode = monitoringMode
        endReportState.reset()
        loggedSourceTracking = false
        await endSignalReader.reset()
        // A stop or a newer start can land while the reader reset awaited.
        // Only the transition that still owns the generation installs state,
        // and it installs the mode that is current now, because a mode change
        // can land in the same wait.
        guard latestLifecycleGeneration == generation, isStarted else { return }
        let currentMode = self.monitoringMode
        if case .sourceLiveness(_, let source) = currentMode {
            // A recording that starts before discovery retained a client
            // asks for a seed, so source liveness is not blind.
            await audioAttributionService.requestTrackedSeedIfNeeded(for: source.sourceBundleID)
            guard latestLifecycleGeneration == generation, isStarted else { return }
        }
        silenceTracker.cancel()
        lastSourceCandidateAt = nil
        if currentMode.performsEvaluation {
            installFallbackEvaluationLoop(interval: fallbackInterval(for: currentMode))
            scheduleEvaluation(.startup)
        } else {
            suspendEvaluationLoop()
        }
    }

    func stop(generation: Int) async {
        guard generation >= latestLifecycleGeneration else { return }
        latestLifecycleGeneration = generation
        await performStop(generation: generation)
    }

    private func performStop(generation: Int) async {
        isStarted = false
        fallbackEvaluationTask?.cancel()
        fallbackEvaluationTask = nil
        debounceEvaluationTask?.cancel()
        debounceEvaluationTask = nil
        evaluationTask?.cancel()
        evaluationTask = nil
        scheduledTrigger = nil
        pendingEvaluationTrigger = nil
        currentFallbackInterval = nil
        signalRefreshState = MeetingSignalRefreshState()
        monitoringMode = .discovery
        endReportState.reset()
        loggedSourceTracking = false
        silenceTracker.cancel()
        lastSourceCandidateAt = nil
        // The cleanup task is assigned before any suspension and chains behind
        // the previous one, so a start that lands mid-cleanup waits for every
        // reset this stop owes instead of beginning a session against state
        // the stop is still clearing.
        let previous = resetTask
        let resetTask = Task { [endSignalReader, audioAttributionService, mediaSessionTracker] in
            await previous?.value
            await endSignalReader.reset()
            await audioAttributionService.reset()
            await mediaSessionTracker.reset()
        }
        self.resetTask = resetTask
        await resetTask.value
        // A newer transition owns the state and the cleanup chain now, so this
        // stop leaves both to it.
        guard latestLifecycleGeneration == generation, !isStarted else { return }
        promptState.resetVisiblePrompt()
        emitPromptUpdate(.hide)
    }

    func scheduleEvaluation(
        _ trigger: MeetingDetectionTrigger,
        monitoringMode: MeetingMonitoringMode
    ) async {
        guard isStarted else { return }
        await applyMonitoringMode(monitoringMode)
        guard monitoringMode.performsEvaluation else { return }
        scheduleEvaluation(trigger)
    }

    private func scheduleEvaluation(_ trigger: MeetingDetectionTrigger) {
        guard isStarted, monitoringMode.performsEvaluation else { return }
        scheduledTrigger = mergeTrigger(scheduledTrigger, with: trigger)
        debounceEvaluationTask?.cancel()

        let delay = debounceDelay(for: trigger)
        debounceEvaluationTask = Task { [weak self] in
            if delay > 0 {
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
            await self?.startScheduledEvaluation()
        }
    }

    func suppress(for duration: TimeInterval = 120) {
        globalSuppressUntil = Date().addingTimeInterval(duration)
        dismissVisiblePromptForSuppression()
    }

    func suppressWhileActive(monitoringMode: MeetingMonitoringMode) async {
        globalSuppressUntil = .distantFuture
        dismissVisiblePromptForSuppression()
        await applyMonitoringMode(monitoringMode)
    }

    func resume(at end: Date, monitoringMode: MeetingMonitoringMode) async {
        globalSuppressUntil = end
        await applyMonitoringMode(monitoringMode)
        scheduleEvaluation(.promptStateChanged)
    }

    func markPromptShown(_ candidate: MeetingCandidate) {
        promptState.markShown(candidate)
        scheduleEvaluation(.promptStateChanged)
    }

    func markPromptAutoDismissed(_ candidate: MeetingCandidate) {
        promptState.markAutoDismissed(candidate)
        log("prompt_auto_dismissed id=\(candidate.logTag)")
        scheduleEvaluation(.promptStateChanged)
    }

    func markPromptUserDismissed(_ candidate: MeetingCandidate) {
        promptState.markUserDismissed(candidate)
        log("prompt_suppressed id=\(candidate.logTag) reason=user_dismissed")
        scheduleEvaluation(.promptStateChanged)
    }

    func markPromptClosed(_ candidate: MeetingCandidate) {
        promptState.markClosed(candidate)
        scheduleEvaluation(.promptStateChanged)
    }

    func markRecordingStarted(
        _ candidate: MeetingCandidate?,
        monitoringMode: MeetingMonitoringMode
    ) async {
        if let candidate {
            log("recording_started id=\(candidate.logTag)")
            associateActiveRecording(with: candidate)
        } else {
            log("recording_started")
        }
        await applyMonitoringMode(monitoringMode)
        scheduleEvaluation(.promptStateChanged)
    }

    private func startScheduledEvaluation() async {
        guard isStarted else { return }
        let trigger = scheduledTrigger ?? .manualRefresh
        scheduledTrigger = nil

        if evaluationTask != nil {
            pendingEvaluationTrigger = mergeTrigger(pendingEvaluationTrigger, with: trigger)
            return
        }

        evaluationTask = Task { [weak self] in
            await self?.runScheduledEvaluations(initialTrigger: trigger)
        }
    }

    private func runScheduledEvaluations(initialTrigger: MeetingDetectionTrigger) async {
        var trigger: MeetingDetectionTrigger? = initialTrigger
        repeat {
            let currentTrigger = trigger ?? .manualRefresh
            pendingEvaluationTrigger = nil
            await evaluateNow(trigger: currentTrigger)
            trigger = pendingEvaluationTrigger
        } while trigger != nil && !Task.isCancelled
        evaluationTask = nil
    }

    private func evaluateNow(trigger: MeetingDetectionTrigger) async {
        let totalStart = Date()
        let now = clock()
        let context = await contextProvider(now)
        guard isStarted else { return }
        monitoringMode = context.monitoringMode
        guard context.monitoringMode.performsEvaluation else {
            suspendEvaluationLoop()
            return
        }
        guard context.detectionEnabled else {
            dismissVisiblePromptForSuppression()
            return
        }

        // The observer owns HAL reads. Evaluation only consumes its last event.
        let deviceMicActive = context.deviceMicActive
        var effectiveSensorAttributions = context.sensorAttributions
        var sourceInputRunning: Bool?
        var livenessRule: MeetingEndRule?
        if case .sourceLiveness(_, let source) = context.monitoringMode {
            let tracked = await audioAttributionService.trackedProcessesSnapshot()
            let signals = await endSignalReader.read(
                source: source,
                trackedProcesses: tracked,
                sensorSnapshot: context.sensorAttributions,
                now: now
            )
            // A stop or a monitoring mode change can land while the read
            // awaited its probes. The signals then belong to a dead session,
            // so they reach neither the controller nor the fresh reader state.
            guard !Task.isCancelled, isStarted, monitoringMode == context.monitoringMode else { return }
            lastSourceInputRunning = signals.trackedClientAvailable && signals.input == .running
            if signals.trackedClientAvailable {
                sourceInputRunning = signals.input == .running
                if signals.input != .running, let bundleID = source.sourceBundleID {
                    effectiveSensorAttributions = SensorAttributionSnapshot(
                        micBundleIDs: context.sensorAttributions.micBundleIDs.filter {
                            !MeetingAutoStopPolicy.bundleIDsReferToSameApp($0, bundleID)
                        },
                        cameraBundleIDs: context.sensorAttributions.cameraBundleIDs,
                        observedAt: context.sensorAttributions.observedAt
                    )
                }
            }
            let rule = MeetingCallEndPolicy.rule(
                for: source,
                trackedClientAvailable: signals.trackedClientAvailable,
                override: context.callEndClassOverride
            )
            livenessRule = rule
            let decision = MeetingCallEndPolicy.decide(
                signals: signals,
                rule: rule,
                grace: context.callEndGraceSeconds,
                now: now
            )
            switch endReportState.observe(
                decision,
                callSeenAlive: MeetingCallEndPolicy.callSeenAlive(signals: signals, rule: rule)
            ) {
            case .newEnd:
                let action = MeetingCallEndPolicy.action(
                    decision: decision,
                    rule: rule,
                    autoStopEnabled: context.meetingAutoStopEnabled
                )
                if let reason = decision.reason {
                    log("\(reason.logLine) action=\(action.logName)")
                }
                await endDecisionHandler(decision, rule, signals)
                guard !Task.isCancelled, isStarted, monitoringMode == context.monitoringMode else { return }
            case .becameAlive:
                silenceTracker.cancel()
                await callEndAliveHandler()
                guard !Task.isCancelled, isStarted, monitoringMode == context.monitoringMode else { return }
            case .repeatedEnd, .none:
                break
            }
        }
        let cheapMediaSignals = MeetingMediaSignalFilter.apply(
            deviceMicActive: deviceMicActive,
            cameraActive: context.cameraActive,
            audioInputProcesses: [],
            sensorAttributions: effectiveSensorAttributions,
            selfAudioActivityActive: context.selfAudioActivityActive,
            selfBundleID: resolver.selfBundleID
        )
        signalRefreshState.hasMicOrCameraSignal = cheapMediaSignals.hasMicOrCameraSignal
        signalRefreshState.hasCalendarEvent = context.calendarEvent != nil
        // A switch to the browser looks at its windows at once, so the app in front counts already here.
        signalRefreshState.foregroundIsMeetingCapableApp = Self.isMeetingCapableApp(context.foregroundBundleID)
        signalRefreshState.hasPromptVisible = context.promptVisibility.isVisible

        if let livenessRule,
           livenessRule.sourceClass == .unreliable,
           context.isRecording {
            silenceTracker.configure(threshold: context.callEndSilenceThresholdSeconds)
            let micQuiet = !cheapMediaSignals.micActive
            let systemQuiet = !context.selfAudioActivityActive
            let silenceDecision = silenceTracker.tick(
                now: now,
                micQuiet: micQuiet,
                systemQuiet: systemQuiet,
                isPaused: context.isPausedRecording,
                sourceClass: livenessRule.sourceClass
            )
            if (!micQuiet || !systemQuiet), endReportState.observeActivity(signal: .silence) {
                await callEndAliveHandler()
                guard !Task.isCancelled, isStarted, monitoringMode == context.monitoringMode else { return }
            }
            if silenceDecision == .scheduleStop {
                let reason = MeetingEndReason(
                    source: livenessRule.source,
                    sourceClass: livenessRule.sourceClass,
                    signal: .silence,
                    corroboratingSignal: nil,
                    ignoredPositiveSignals: []
                )
                var syntheticSignals = MeetingEndSignals()
                syntheticSignals.observedAt = now
                guard !Task.isCancelled, isStarted, monitoringMode == context.monitoringMode else { return }
                if endReportState.shouldReportEnd(reason) {
                    let action = MeetingCallEndPolicy.action(
                        decision: .ended(reason),
                        rule: livenessRule,
                        autoStopEnabled: context.meetingAutoStopEnabled
                    )
                    log("\(reason.logLine) action=\(action.logName)")
                    await endDecisionHandler(.ended(reason), livenessRule, syntheticSignals)
                }
            }
        }

        let globallySuppressed = isGloballySuppressed(now: now)
        let audioEvidence = MeetingAudioAttributionEvidence(
            deviceMicActive: deviceMicActive,
            selfAudioActivityActive: context.selfAudioActivityActive,
            externalMicBundleIDs: MeetingMediaSignalFilter.externalMicBundleIDs(
                context.sensorAttributions,
                selfBundleID: resolver.selfBundleID
            )
        )
        let refreshDecision = refreshPolicy.decision(
            trigger: trigger,
            state: signalRefreshState,
            monitoringMode: context.monitoringMode,
            audioEvidence: audioEvidence,
            suppressAudioAttribution: globallySuppressed,
            now: now
        )
        async let audioAttributionResult = audioAttributionService.activeInputProcesses(
            refreshFull: refreshDecision.refreshAudioAttribution,
            refreshTracked: refreshDecision.refreshTrackedAudioProcesses,
            episode: refreshDecision.audioAttributionEpisode,
            onChange: { [weak self] in await self?.scheduleEvaluation(.audioAttributionChanged) }
        )
        let collectedSignals = await signalCollector.collect(
            runningApps: context.runningApps,
            foregroundBundleID: context.foregroundBundleID,
            monitoringMode: context.monitoringMode,
            refreshBrowserMeetings: refreshDecision.refreshBrowserMeetings,
            refreshPolicy: refreshPolicy,
            refreshState: signalRefreshState,
            now: now
        )
        let audioResult = await audioAttributionResult
        guard !Task.isCancelled,
              isStarted,
              monitoringMode == context.monitoringMode else { return }
        if case .sourceLiveness(_, let source) = context.monitoringMode, !loggedSourceTracking {
            loggedSourceTracking = true
            let trackedNow = await audioAttributionService.trackedProcessesSnapshot()
            guard !Task.isCancelled,
                  isStarted,
                  monitoringMode == context.monitoringMode else { return }
            let matching = source.sourceBundleID.map { bundle in
                trackedNow.filter { MeetingAutoStopPolicy.bundleIDsReferToSameApp($0.bundleID, bundle) }.count
            } ?? 0
            if matching == 0 {
                log("call_end_client_tracking source=\(MeetingCallEndPolicy.source(for: source).rawValue) source_bundle=\(source.sourceBundleID ?? "none") tracked=\(trackedNow.count) matching=\(matching)")
            }
        }
        if refreshDecision.refreshBrowserMeetings {
            signalRefreshState.lastBrowserRefreshAt = now
        }
        for bundleID in collectedSignals.activeTabFallbackAttemptedBundleIDs {
            signalRefreshState.lastActiveTabFallbackAttemptAtByBundleID[bundleID] = now
        }

        if let line = callSignalLogState.lineIfDue(
            now: now,
            isRecording: context.isRecording,
            micActive: cheapMediaSignals.micActive,
            systemActive: context.selfAudioActivityActive
        ) {
            Self.logger.notice("\(line, privacy: .public)")
            fputs("[meeting-monitor] \(line)\n", stderr)
        }
        let rawAudioInputProcesses = mergedAudioInputProcesses(
            context.monitoringMode.allowsFullAudioAttribution
                && refreshDecision.audioAttributionEpisode != nil
                ? audioResult.processes
                : (sourceInputRunning == true ? audioResult.processes : []),
            sensorAttributions: effectiveSensorAttributions,
            runningProcessIDsByBundleID: collectedSignals.runningProcessIDsByBundleID,
            monitoringMode: context.monitoringMode
        )
        let mediaSignals = MeetingMediaSignalFilter.apply(
            deviceMicActive: deviceMicActive,
            cameraActive: context.cameraActive,
            audioInputProcesses: rawAudioInputProcesses,
            sensorAttributions: effectiveSensorAttributions,
            selfAudioActivityActive: context.selfAudioActivityActive,
            selfBundleID: resolver.selfBundleID
        )

        let snapshot = MeetingSignalSnapshot(
            micActive: mediaSignals.micActive,
            cameraActive: mediaSignals.cameraActive,
            calendarEvent: context.calendarEvent,
            runningApps: collectedSignals.runningApps,
            browserMeetings: collectedSignals.browserMeetings,
            audioInputProcesses: mediaSignals.audioInputProcesses,
            foregroundBundleID: collectedSignals.foregroundBundleID,
            now: now
        )

        let resolverStart = Date()
        let rawResolvedCandidate = resolver.resolve(snapshot)
        if case .sourceLiveness(_, let source) = context.monitoringMode {
            if let rawResolvedCandidate,
               MeetingAutoStopPolicy.matches(candidate: rawResolvedCandidate, source: source) {
                if let last = lastSourceCandidateAt,
                   context.isRecording,
                   now.timeIntervalSince(last) >= context.callEndSplitThresholdSeconds {
                    let gap = now.timeIntervalSince(last)
                    lastSourceCandidateAt = now
                    await nextCallHandler(rawResolvedCandidate, gap)
                } else {
                    lastSourceCandidateAt = now
                }
            } else if let rawResolvedCandidate, context.isRecording {
                let gap = lastSourceCandidateAt.map { now.timeIntervalSince($0) }
                await nextCallHandler(rawResolvedCandidate, gap)
            }
        } else if context.monitoringMode == .discovery {
            lastSourceCandidateAt = nil
        }
        let resolvedActivityCandidate = scopedActivityCandidate(
            rawResolvedCandidate,
            monitoringMode: context.monitoringMode
        )
        if !refreshDecision.refreshAudioAttribution || audioResult.startedRefresh {
            signalRefreshState.audioAttributionAttempt = refreshPolicy.audioAttributionAttemptState(
                after: refreshDecision,
                current: signalRefreshState.audioAttributionAttempt,
                resolvedCandidate: resolvedActivityCandidate != nil,
                now: now
            )
        }
        let resolverDuration = Date().timeIntervalSince(resolverStart)
        let stabilizedActivityCandidate = await mediaSessionTracker.stabilize(
            candidate: resolvedActivityCandidate,
            snapshot: snapshot
        )
        let activityCandidate = scopedActivityCandidate(
            MeetingCalendarAssociation.sanitize(stabilizedActivityCandidate, calendarEvent: context.calendarEvent),
            monitoringMode: context.monitoringMode
        )
        let unmutedActivityCandidate = isMuted(
            activityCandidate,
            mutedBundleIDs: context.mutedBundleIDs
        ) ? nil : activityCandidate?.withSourceInputRunning(sourceInputRunning)
        if context.isRecording,
           let unmutedActivityCandidate {
            // Manual recordings can begin before the meeting app becomes active.
            // Consume a media-backed session only after capture has really started,
            // so failed startups remain retryable and recurring URL-only candidates
            // are not suppressed for the lifetime of the app.
            associateActiveRecording(with: unmutedActivityCandidate)
        }
        emitActivityUpdate(unmutedActivityCandidate)
        let candidate = globallySuppressed ? nil : unmutedActivityCandidate
        logCandidateIfChanged(candidate)
        updateRefreshState(
            micActive: mediaSignals.micActive,
            cameraActive: mediaSignals.cameraActive,
            calendarEvent: context.calendarEvent,
            browserMeetings: collectedSignals.browserMeetings,
            foregroundBundleID: collectedSignals.foregroundBundleID,
            visibility: context.promptVisibility,
            candidate: unmutedActivityCandidate,
            keepSuspicious: context.monitoringMode.performsEvaluation
                && context.monitoringMode != .discovery,
            now: now
        )

        let decision = promptState.evaluate(
            candidate: candidate,
            detectionEnabled: context.detectionEnabled,
            isRecording: context.isRecording,
            isStartingRecording: context.isStartingRecording,
            isCalendarNotificationVisible: context.isCalendarNotificationVisible,
            visibility: context.promptVisibility,
            now: now
        )

        switch decision.action {
        case .show:
            guard let candidate = decision.candidate else { return }
            log("prompt_shown id=\(candidate.logTag) platform=\(candidate.platform.displayName) app=\(candidate.appName)")
            emitPromptUpdate(.show(candidate))
        case .hide:
            emitPromptUpdate(.hide)
        case .none:
            logSuppressionIfNeeded(decision)
        }

        let nextDecision = refreshPolicy.decision(
            trigger: .fallbackTimer,
            state: signalRefreshState,
            monitoringMode: context.monitoringMode,
            audioEvidence: audioEvidence,
            suppressAudioAttribution: globallySuppressed,
            now: now
        )
        installFallbackEvaluationLoop(interval: nextDecision.fallbackInterval)
        logEvaluation(
            trigger: trigger,
            decision: refreshDecision,
            timings: MeetingCollectionTimings(
                browserDuration: collectedSignals.timings.browserDuration,
                audioAttributionDuration: audioResult.duration
            ),
            resolverDuration: resolverDuration,
            totalDuration: Date().timeIntervalSince(totalStart)
        )
    }

    private func dismissVisiblePromptForSuppression() {
        promptState.resetVisiblePrompt()
        emitPromptUpdate(.hide)
    }

    private func emitPromptUpdate(_ update: MeetingPromptUpdate) {
        Task { @MainActor [promptHandler] in
            promptHandler(update)
        }
    }

    private func emitActivityUpdate(_ candidate: MeetingCandidate?) {
        Task { @MainActor [activityHandler] in
            activityHandler(candidate)
        }
    }

    private func isGloballySuppressed(now: Date) -> Bool {
        guard let until = globalSuppressUntil else { return false }
        if now >= until {
            globalSuppressUntil = nil
            return false
        }
        return true
    }

    private func isMuted(_ candidate: MeetingCandidate?, mutedBundleIDs: Set<String>) -> Bool {
        guard let sourceBundleID = candidate?.sourceBundleID else { return false }
        return mutedBundleIDs.contains(sourceBundleID)
    }

    private func logCandidateIfChanged(_ candidate: MeetingCandidate?) {
        guard candidate?.id != lastLoggedCandidateID else { return }
        lastLoggedCandidateID = candidate?.id
        if let candidate {
            log("candidate_detected id=\(candidate.logTag) platform=\(candidate.platform.displayName) app=\(candidate.appName)")
        }
    }

    private func logSuppressionIfNeeded(_ decision: MeetingPromptDecision) {
        guard let candidate = decision.candidate else {
            lastSuppressionLogKey = nil
            return
        }
        let key = "\(candidate.id):\(decision.reason)"
        guard key != lastSuppressionLogKey else { return }
        lastSuppressionLogKey = key
        switch decision.reason {
        case .autoDismissedSuppression:
            log("prompt_suppressed id=\(candidate.logTag) reason=auto_dismissed")
        case .userDismissedSuppression:
            log("prompt_suppressed id=\(candidate.logTag) reason=user_dismissed")
        case .recordingStartedSuppression:
            log("prompt_suppressed id=\(candidate.logTag) reason=recording_started")
        case .calendarNotificationVisible:
            log("prompt_suppressed id=\(candidate.logTag) reason=calendar_notification_visible")
        case .recording:
            log("prompt_suppressed id=\(candidate.logTag) reason=recording")
        default:
            break
        }
    }

    private func applyMonitoringMode(_ newMode: MeetingMonitoringMode) async {
        guard newMode != monitoringMode else { return }

        monitoringMode = newMode
        endReportState.reset()
        lastSourceInputRunning = false
        loggedSourceTracking = false
        await endSignalReader.reset()
        // A stop or a newer mode change can land while the reset awaited.
        // Only the transition that still owns the mode touches the loop.
        guard monitoringMode == newMode, isStarted else { return }
        if case .sourceLiveness(_, let source) = newMode {
            // A source-liveness start whose tracked list lacks the source's
            // client asks for a seed, so every later poll can read it.
            await audioAttributionService.requestTrackedSeedIfNeeded(for: source.sourceBundleID)
            guard monitoringMode == newMode, isStarted else { return }
        }
        silenceTracker.cancel()
        lastSourceCandidateAt = nil
        log("monitoring_mode_changed mode=\(monitoringModeLogName(newMode))")
        if newMode.performsEvaluation {
            installFallbackEvaluationLoop(interval: fallbackInterval(for: newMode))
        } else {
            suspendEvaluationLoop()
        }
    }

    func keepRecordingAfterCallEnd(countdownSeconds: TimeInterval) {
        silenceTracker.keepRecording(now: clock(), countdown: countdownSeconds)
        endReportState.noteKeepRecording()
    }

    /// Judges the waiting end again under a changed setting.
    func resetCallEndReportState() {
        endReportState.reset()
        silenceTracker.rejudge()
    }

    /// Whether the last look at the recorded call found its microphone client running.
    func isSourceInputRunning() -> Bool { lastSourceInputRunning }

    #if DEBUG
    /// A test sets the clock, so a threshold passes without waiting for it.
    func setClock(_ clock: @escaping @Sendable () -> Date) {
        self.clock = clock
    }

    func testingEvaluateNow(trigger: MeetingDetectionTrigger = .manualRefresh) async {
        await evaluateNow(trigger: trigger)
    }
    #endif

    private func suspendEvaluationLoop() {
        fallbackEvaluationTask?.cancel()
        fallbackEvaluationTask = nil
        debounceEvaluationTask?.cancel()
        debounceEvaluationTask = nil
        scheduledTrigger = nil
        pendingEvaluationTrigger = nil
        currentFallbackInterval = nil
        signalRefreshState.hasActiveCandidate = false
        emitActivityUpdate(nil)
    }

    private func fallbackInterval(for mode: MeetingMonitoringMode) -> TimeInterval {
        switch mode {
        case .discovery:
            return refreshPolicy.idleFallbackInterval
        case .sourceLiveness:
            return refreshPolicy.suspiciousFallbackInterval
        case .suspended:
            return refreshPolicy.idleFallbackInterval
        }
    }

    private func monitoringModeLogName(_ mode: MeetingMonitoringMode) -> String {
        switch mode {
        case .discovery:
            return "discovery"
        case .sourceLiveness:
            return "source_liveness"
        case .suspended:
            return "suspended"
        }
    }

    private func installFallbackEvaluationLoop(interval: TimeInterval) {
        guard currentFallbackInterval != interval else { return }
        currentFallbackInterval = interval
        fallbackEvaluationTask?.cancel()
        fallbackEvaluationTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                await self?.scheduleEvaluation(.fallbackTimer)
            }
        }
    }

    private func mergedAudioInputProcesses(
        _ coreAudioProcesses: [AudioProcessActivity],
        sensorAttributions: SensorAttributionSnapshot,
        runningProcessIDsByBundleID: [String: pid_t],
        monitoringMode: MeetingMonitoringMode
    ) -> [AudioProcessActivity] {
        var processes = coreAudioProcesses
        let existingBundleIDs = Set(coreAudioProcesses.map(\.bundleID))

        let sourceBundleID: String?
        switch monitoringMode {
        case .sourceLiveness(_, let source):
            sourceBundleID = source.sourceBundleID
        case .discovery, .suspended:
            sourceBundleID = nil
        }

        let sensorBundleIDs = sensorAttributions.micBundleIDs
            .union(sensorAttributions.cameraBundleIDs)
            .sorted()

        for attributedBundleID in sensorBundleIDs {
            let bundleID: String
            if let sourceBundleID {
                guard MeetingAutoStopPolicy.bundleIDsReferToSameApp(attributedBundleID, sourceBundleID) else { continue }
                bundleID = sourceBundleID
            } else {
                bundleID = attributedBundleID
            }

            let appName = MeetingCandidateResolver.browserApps[bundleID]
                ?? MeetingCandidateResolver.dedicatedApps[bundleID]?.name
            guard let appName else { continue }
            guard !existingBundleIDs.contains(bundleID),
                  !existingBundleIDs.contains(where: { helperBundleID in
                      MeetingAutoStopPolicy.bundleIDsReferToSameApp(helperBundleID, bundleID)
                  }) else {
                continue
            }

            processes.append(AudioProcessActivity(
                pid: runningProcessIDsByBundleID[bundleID] ?? 0,
                bundleID: bundleID,
                appName: appName,
                isRunningInput: true,
                // Full duplex was established during discovery. While tracking
                // that exact source, a current Control Center attribution is
                // sufficient positive liveness evidence without another HAL
                // process enumeration, and the fabricated process stays duplex
                // so a URL-less browser candidate keeps resolving while its
                // source is tracked.
                isRunningOutput: sourceBundleID != nil
            ))
        }

        return processes
    }

    private func scopedActivityCandidate(
        _ candidate: MeetingCandidate?,
        monitoringMode: MeetingMonitoringMode
    ) -> MeetingCandidate? {
        guard case .sourceLiveness(_, let source) = monitoringMode else {
            return candidate
        }
        guard let candidate else { return nil }
        return MeetingAutoStopPolicy.matches(candidate: candidate, source: source) ? candidate : nil
    }

    private func debounceDelay(for trigger: MeetingDetectionTrigger) -> TimeInterval {
        switch trigger {
        case .startup, .fallbackTimer:
            return 0
        case .micChanged, .cameraChanged, .sensorAttributionChanged, .audioAttributionChanged, .workspaceActivated,
             .calendarChanged, .promptStateChanged, .manualRefresh:
            return refreshPolicy.debounceDelay
        }
    }

    private func mergeTrigger(
        _ existing: MeetingDetectionTrigger?,
        with newTrigger: MeetingDetectionTrigger
    ) -> MeetingDetectionTrigger {
        guard let existing else { return newTrigger }
        return triggerPriority(newTrigger) >= triggerPriority(existing) ? newTrigger : existing
    }

    private func triggerPriority(_ trigger: MeetingDetectionTrigger) -> Int {
        switch trigger {
        case .startup: return 9
        case .micChanged, .sensorAttributionChanged, .audioAttributionChanged, .cameraChanged: return 8
        case .workspaceActivated, .calendarChanged: return 7
        case .promptStateChanged, .manualRefresh: return 6
        case .fallbackTimer: return 1
        }
    }

    private func updateRefreshState(
        micActive: Bool,
        cameraActive: Bool,
        calendarEvent: CalendarEventContext?,
        browserMeetings: [BrowserMeetingContext],
        foregroundBundleID: String?,
        visibility: MeetingPromptVisibility,
        candidate: MeetingCandidate?,
        keepSuspicious: Bool = false,
        now: Date
    ) {
        signalRefreshState.hasMicOrCameraSignal = micActive || cameraActive
        signalRefreshState.hasRecentBrowserMeeting = !browserMeetings.isEmpty
        signalRefreshState.hasActiveCandidate = candidate != nil || keepSuspicious
        signalRefreshState.hasPromptVisible = visibility.isVisible
        signalRefreshState.hasCalendarEvent = calendarEvent != nil
        signalRefreshState.foregroundIsMeetingCapableApp = Self.isMeetingCapableApp(foregroundBundleID)
        signalRefreshState.lastSuspicionAt = refreshPolicy.suspicionDate(
            state: signalRefreshState,
            now: now,
            resolvedCandidate: candidate
        )
    }

    private static func isMeetingCapableApp(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return MeetingCandidateResolver.browserApps[bundleID] != nil
            || MeetingCandidateResolver.dedicatedApps[bundleID] != nil
    }

    private func associateActiveRecording(with candidate: MeetingCandidate) {
        if promptState.markRecordingStarted(candidate) {
            log("recording_session_consumed id=\(candidate.logTag)")
        }
    }

    private func logEvaluation(
        trigger: MeetingDetectionTrigger,
        decision: MeetingSignalRefreshDecision,
        timings: MeetingCollectionTimings,
        resolverDuration: TimeInterval,
        totalDuration: TimeInterval
    ) {
        Self.logger.notice(
            "evaluation trigger=\(String(describing: trigger), privacy: .public) mode=\(String(describing: decision.mode), privacy: .public) browser_ms=\(timings.browserMilliseconds, privacy: .public) audio_ms=\(timings.audioAttributionMilliseconds, privacy: .public) resolver_ms=\(Int(resolverDuration * 1000), privacy: .public) total_ms=\(Int(totalDuration * 1000), privacy: .public) refresh_browser=\(decision.refreshBrowserMeetings, privacy: .public) refresh_audio=\(decision.refreshAudioAttribution, privacy: .public) refresh_tracked_audio=\(decision.refreshTrackedAudioProcesses, privacy: .public)"
        )
    }

    private func log(_ message: String) {
        Self.logger.notice("\(message, privacy: .public)")
        fputs("[meeting-monitor] \(message)\n", stderr)
    }
}

// MARK: - 8. MEETING COLLECTED SIGNALS
private struct MeetingCollectedSignals {
    let runningApps: [RunningAppInfo]
    let browserMeetings: [BrowserMeetingContext]
    let foregroundBundleID: String?
    let runningProcessIDsByBundleID: [String: pid_t]
    let activeTabFallbackAttemptedBundleIDs: Set<String>
    let timings: MeetingCollectionTimings
}

// MARK: - 9. MEETING COLLECTION TIMINGS
private struct MeetingCollectionTimings {
    let browserDuration: TimeInterval
    let audioAttributionDuration: TimeInterval

    var browserMilliseconds: Int { Int(browserDuration * 1000) }
    var audioAttributionMilliseconds: Int { Int(audioAttributionDuration * 1000) }
}

// MARK: - 10. AUDIO ATTRIBUTION RESULT
struct AudioAttributionResult {
    let processes: [AudioProcessActivity]
    let trackedProcesses: [AudioProcessActivity]
    let duration: TimeInterval
    let startedRefresh: Bool
}

// MARK: - 11. AUDIO ATTRIBUTION SERVICE
/// A blocked HAL observation never holds the detector actor or queues another
/// scan. Completion is the wake-up event; reset invalidates the result without
/// pretending the native work was cancelled.
actor AudioAttributionService {
    typealias Collect = ([AudioProcessActivity]?) -> [AudioProcessActivity]
    typealias Reacquire = (Set<pid_t>) -> [AudioProcessActivity]
    typealias ProcessLivenessProbe = (ProcessIdentity) -> Bool

    /// A tracked client whose refresh lost its CoreAudio object while its
    /// process still runs. It stays outside the tracked list so it feeds no
    /// mic evidence, and it is retried only inside a bounded recovery window.
    private struct StaleEntry {
        let activity: AudioProcessActivity
        let staleSince: Date
    }

    private let collect: Collect
    private let reacquireClients: Reacquire
    private let processLiveness: ProcessLivenessProbe
    private let reacquireThrottle: TimeInterval
    private let staleRecoveryWindow: TimeInterval
    private let queue = DispatchQueue(label: "com.skilled.transcriber.meeting-process-observation")
    private var trackedProcesses: [AudioProcessActivity] = []
    private var staleProcesses: [pid_t: StaleEntry] = [:]
    private var lastReacquireAt: Date?
    private var cachedEpisode: MeetingAudioAttributionEpisode?
    private var observationTask: Task<Void, Never>?
    private var pendingSeedBundleID: String?
    private var generation = 0

    init(
        collect: Collect? = nil,
        reacquireClients: Reacquire? = nil,
        processLiveness: ProcessLivenessProbe? = nil,
        reacquireThrottle: TimeInterval = 3,
        staleRecoveryWindow: TimeInterval = 30,
        makeCollector: @escaping () -> AudioProcessAttributionCollector = { AudioProcessAttributionCollector() }
    ) {
        self.collect = collect ?? { tracked in
            let collector = makeCollector()
            return tracked.map { collector.refreshTrackedProcesses($0) } ?? collector.activeInputProcesses()
        }
        self.reacquireClients = reacquireClients ?? { pids in
            makeCollector().processActivities(pids: pids)
        }
        self.processLiveness = processLiveness ?? { $0.isRunning }
        self.reacquireThrottle = reacquireThrottle
        self.staleRecoveryWindow = staleRecoveryWindow
    }

    func activeInputProcesses(
        refreshFull: Bool,
        refreshTracked: Bool,
        episode: MeetingAudioAttributionEpisode?,
        onChange: @escaping () async -> Void
    ) -> AudioAttributionResult {
        // A full discovery enumeration needs mic evidence. A tracked refresh
        // reads only the retained objects, so it runs whenever the policy asks
        // for one, independent of the mic evidence: the release of a call that
        // ended while its app stayed open must stay readable after the mic
        // goes idle, and the re-acquisition below stays gated on a stale entry
        // inside its bounded recovery window.
        let fullRefresh = refreshFull && episode != nil
        let started = (fullRefresh || refreshTracked) && observationTask == nil
        if started {
            let token = generation
            let tracked = fullRefresh ? nil : trackedProcesses
            observationTask = Task { [self, collect, reacquireClients, queue] in
                let began = Date()
                let refreshed: [AudioProcessActivity] = await withCheckedContinuation { continuation in
                    queue.async { continuation.resume(returning: collect(tracked)) }
                }
                guard generation == token else {
                    observationTask = nil
                    return
                }
                var processes = refreshed
                if let previous = tracked {
                    processes = reconcileTrackedRefresh(refreshed, previous: previous, now: Date())
                    if !staleProcesses.isEmpty, shouldAttemptReacquire(now: Date()) {
                        let wanted = Set(staleProcesses.keys)
                        let found: [AudioProcessActivity] = await withCheckedContinuation { continuation in
                            queue.async { continuation.resume(returning: reacquireClients(wanted)) }
                        }
                        guard generation == token else {
                            observationTask = nil
                            return
                        }
                        lastReacquireAt = Date()
                        processes = mergeReacquired(found, into: processes)
                    }
                }
                let elapsed = Date().timeIntervalSince(began)
                // A tracked refresh that changed nothing wakes nobody. It runs on
                // every poll of a recording, and each wake costs an evaluation.
                let changed = tracked.map { $0 != processes } ?? true
                    || (episode != nil && cachedEpisode != episode)
                trackedProcesses = processes
                // A refresh that ran without mic evidence must not relabel
                // the cached list with a nil episode, or the next evaluation
                // would read the list as collected under no episode.
                if let episode { cachedEpisode = episode }
                // The reference stays held until the state is applied, so a
                // waiter never reads a snapshot from before this pass landed.
                observationTask = nil
                fputs("[meeting-detection] process observation completed duration_ms=\(Int(elapsed * 1000))\n", stderr)
                startPendingSeedIfPossible()
                if changed { await onChange() }
            }
        }
        return AudioAttributionResult(
            processes: cachedEpisode == episode ? trackedProcesses.filter { $0.isRunningInput } : [],
            trackedProcesses: cachedEpisode == episode ? trackedProcesses : [],
            duration: 0,
            startedRefresh: started
        )
    }

    /// Asks for one full discovery scan when source liveness begins with no
    /// client for the source. The scan runs in the background so the detector
    /// actor stays free, keeps only clients of the source bundle and retries
    /// after an in-flight observation when it could not start.
    func requestTrackedSeedIfNeeded(for bundleID: String?) {
        guard let bundleID else {
            trackedProcesses = []
            staleProcesses = [:]
            pendingSeedBundleID = nil
            return
        }
        let sameApp = MeetingAutoStopPolicy.bundleIDsReferToSameApp
        trackedProcesses = trackedProcesses.filter { sameApp($0.bundleID, bundleID) }
        staleProcesses = staleProcesses.filter { sameApp($0.value.activity.bundleID, bundleID) }
        if trackedProcesses.contains(where: { sameApp($0.bundleID, bundleID) }) {
            pendingSeedBundleID = nil
            return
        }
        pendingSeedBundleID = bundleID
        startPendingSeedIfPossible()
    }

    private func startPendingSeedIfPossible() {
        guard let bundleID = pendingSeedBundleID, observationTask == nil else { return }
        pendingSeedBundleID = nil
        let sameApp = MeetingAutoStopPolicy.bundleIDsReferToSameApp
        guard !trackedProcesses.contains(where: { sameApp($0.bundleID, bundleID) }) else { return }
        let token = generation
        let began = Date()
        observationTask = Task { [self, collect, queue] in
            let refreshed: [AudioProcessActivity] = await withCheckedContinuation { continuation in
                queue.async { continuation.resume(returning: collect(nil)) }
            }
            guard generation == token else {
                observationTask = nil
                startPendingSeedIfPossible()
                return
            }
            let matching = refreshed.filter {
                MeetingAutoStopPolicy.bundleIDsReferToSameApp($0.bundleID, bundleID)
            }
            trackedProcesses = matching
            staleProcesses = [:]
            observationTask = nil
            fputs("[meeting-detection] tracked seed completed duration_ms=\(Int(Date().timeIntervalSince(began) * 1000)) source_bundle=\(bundleID) count=\(matching.count)\n", stderr)
            startPendingSeedIfPossible()
        }
    }

    /// A tracked refresh that lost entries can be a transient miss, so a
    /// pruned client whose process still runs stays remembered by pid for
    /// re-acquisition instead of leaving tracking for the rest of the call. A
    /// client whose process is gone is a real quit and leaves tracking, which
    /// lets the reader read the release through its own liveness probe. The
    /// liveness probe receives the remembered process identity, so a pid that
    /// was reused by another process reads as gone. The remembering is
    /// bounded: an entry that stays stale past the recovery window is
    /// dropped, so a client that never recreates its audio object cannot keep
    /// a throttled full process enumeration running for the rest of the
    /// recording.
    private func reconcileTrackedRefresh(
        _ refreshed: [AudioProcessActivity],
        previous: [AudioProcessActivity],
        now: Date
    ) -> [AudioProcessActivity] {
        let refreshedPIDs = Set(refreshed.map(\.pid))
        for entry in previous where !refreshedPIDs.contains(entry.pid) {
            let identity = ProcessIdentity(
                pid: entry.pid, startTime: entry.processStartTime, bundleID: entry.bundleID
            )
            if processLiveness(identity) {
                if staleProcesses[entry.pid] == nil {
                    staleProcesses[entry.pid] = StaleEntry(activity: entry, staleSince: now)
                }
            } else {
                staleProcesses.removeValue(forKey: entry.pid)
            }
        }
        for pid in refreshedPIDs {
            staleProcesses.removeValue(forKey: pid)
        }
        let expired = staleProcesses.filter {
            now.timeIntervalSince($0.value.staleSince) >= staleRecoveryWindow
        }.map(\.key)
        for pid in expired {
            staleProcesses.removeValue(forKey: pid)
        }
        let dead = staleProcesses.filter { pid, stale in
            !processLiveness(ProcessIdentity(
                pid: pid, startTime: stale.activity.processStartTime, bundleID: stale.activity.bundleID
            ))
        }.map(\.key)
        for pid in dead {
            staleProcesses.removeValue(forKey: pid)
        }
        return refreshed
    }

    private func shouldAttemptReacquire(now: Date) -> Bool {
        guard let lastReacquireAt else { return true }
        return now.timeIntervalSince(lastReacquireAt) >= reacquireThrottle
    }

    /// A re-acquired client replaces its stale entry with the fresh object and
    /// leaves the stale set. A found activity is merged only when it belongs
    /// to the same app and the same process as the stale entry: a pid can be
    /// reused after the original process quits, and merging a different
    /// process would feed its audio activity into the tracked list as mic
    /// evidence. An unverifiable start time merges only when the found process
    /// already ran when the entry went stale, which is the one layout a
    /// transient read failure can produce for the same process. A stale pid
    /// the enumeration did not find stays remembered so a later pass can try
    /// again.
    private func mergeReacquired(
        _ found: [AudioProcessActivity],
        into processes: [AudioProcessActivity]
    ) -> [AudioProcessActivity] {
        var merged = processes
        for entry in found {
            guard let stale = staleProcesses[entry.pid] else { continue }
            guard MeetingAutoStopPolicy.bundleIDsReferToSameApp(entry.bundleID, stale.activity.bundleID) else {
                continue
            }
            switch ProcessIdentity.compareStartTimes(entry.processStartTime, stale.activity.processStartTime) {
            case .same:
                break
            case .different:
                continue
            case .unverifiable:
                guard let foundStart = entry.processStartTime,
                      stale.activity.processStartTime == nil,
                      Date(timeIntervalSince1970: foundStart) <= stale.staleSince else { continue }
            }
            staleProcesses.removeValue(forKey: entry.pid)
            if let index = merged.firstIndex(where: { $0.pid == entry.pid }) {
                merged[index] = entry
            } else {
                merged.append(entry)
            }
        }
        return merged
    }

    func trackedProcessesSnapshot() -> [AudioProcessActivity] {
        trackedProcesses
    }

    func waitForObservation() async {
        while let task = observationTask {
            await task.value
        }
    }

    func reset() {
        generation += 1
        trackedProcesses = []
        staleProcesses = [:]
        lastReacquireAt = nil
        cachedEpisode = nil
        pendingSeedBundleID = nil
    }
}

// MARK: - 12. MEETING SIGNAL COLLECTOR
private actor MeetingSignalCollector {
    private let browserCollector = BrowserMeetingActivityCollector()

    func collect(
        runningApps: [RunningAppSnapshot],
        foregroundBundleID: String?,
        monitoringMode: MeetingMonitoringMode,
        refreshBrowserMeetings: Bool,
        refreshPolicy: MeetingSignalRefreshPolicy,
        refreshState: MeetingSignalRefreshState,
        now: Date
    ) async -> MeetingCollectedSignals {
        var activeTabFallbackAttemptedBundleIDs = Set<String>()
        let browserStart = Date()
        let browserProbeApps = scopedBrowserProbeApps(
            runningApps,
            monitoringMode: monitoringMode
        )
        let browserMeetings = await browserCollector.collect(
            runningApps: browserProbeApps,
            refresh: refreshBrowserMeetings,
            now: now
        ) { bundleID in
            guard refreshPolicy.allowsActiveTabFallbackProbe(for: bundleID, state: refreshState, now: now) else {
                return false
            }
            activeTabFallbackAttemptedBundleIDs.insert(bundleID)
            return true
        }
        let browserDuration = Date().timeIntervalSince(browserStart)

        return MeetingCollectedSignals(
            runningApps: runningApps.map {
                RunningAppInfo(bundleID: $0.bundleID, isActive: $0.isActive)
            },
            browserMeetings: browserMeetings,
            foregroundBundleID: foregroundBundleID,
            runningProcessIDsByBundleID: runningProcessIDsByBundleID(from: runningApps),
            activeTabFallbackAttemptedBundleIDs: activeTabFallbackAttemptedBundleIDs,
            timings: MeetingCollectionTimings(
                browserDuration: browserDuration,
                audioAttributionDuration: 0
            )
        )
    }

    private func runningProcessIDsByBundleID(from apps: [RunningAppSnapshot]) -> [String: pid_t] {
        var processIDs: [String: pid_t] = [:]
        for app in apps where processIDs[app.bundleID] == nil {
            processIDs[app.bundleID] = app.processIdentifier
        }
        return processIDs
    }

    private func scopedBrowserProbeApps(
        _ apps: [RunningAppSnapshot],
        monitoringMode: MeetingMonitoringMode
    ) -> [RunningAppSnapshot] {
        guard case .sourceLiveness(_, let source) = monitoringMode,
              let sourceBundleID = source.sourceBundleID else {
            return apps
        }
        return apps.filter { MeetingAutoStopPolicy.bundleIDsReferToSameApp($0.bundleID, sourceBundleID) }
    }


}
