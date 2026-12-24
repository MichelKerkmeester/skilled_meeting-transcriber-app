// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Session
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import FluidAudio
import ApplicationServices
import CoreAudio
import Foundation
import TranscriberCore
import os

// MARK: - 2. MEETING CHUNK COLLECTOR
final class MeetingChunkCollector {
    private struct PendingTask {
        let id: UUID
        let task: Task<[SpeechSegment], Never>
    }

    private struct State {
        // Only in-flight tasks live here. Completed tasks are retired into
        // completedSegments so Task objects and their captured state don't
        // accumulate for the full meeting duration.
        var pendingTasks: [PendingTask] = []
        var completedSegments: [SpeechSegment] = []
        var isClosed = false
    }

    private let lock = OSAllocatedUnfairLock(initialState: State())

    /// Register a transcription task. Returns the retire ID to pass to retire(id:segments:)
    /// once the task completes.
    func add(_ task: Task<[SpeechSegment], Never>, id: UUID = UUID()) -> (registered: Bool, retireID: UUID) {
        let registered = lock.withLock { state in
            guard !state.isClosed else { return false }
            state.pendingTasks.append(PendingTask(id: id, task: task))
            return true
        }
        return (registered, id)
    }

    /// Move a completed task's result into the collector and drop the Task reference.
    /// Must be called from the watcher Task after awaiting the transcription task's value.
    func retire(id: UUID, segments: [SpeechSegment]) -> Bool {
        lock.withLock { state in
            guard !state.isClosed else { return false }
            state.completedSegments.append(contentsOf: segments)
            state.pendingTasks.removeAll { $0.id == id }
            return true
        }
    }

    func closeAndDrainSortedSegments() async -> [SpeechSegment] {
        let (tasksToAwait, alreadyCompleted) = lock.withLock { state in
            state.isClosed = true
            let tasks = state.pendingTasks.map { $0.task }
            let completed = state.completedSegments
            state.pendingTasks.removeAll()
            state.completedSegments.removeAll()
            return (tasks, completed)
        }

        var segments = alreadyCompleted
        for task in tasksToAwait {
            segments.append(contentsOf: await task.value)
        }

        return segments.sorted { lhs, rhs in
            if lhs.start == rhs.start {
                return lhs.text < rhs.text
            }
            return lhs.start < rhs.start
        }
    }

    func waitUntilRetired() async {
        while true {
            let tasks = lock.withLock { $0.pendingTasks.map(\.task) }
            guard !tasks.isEmpty else { return }
            for task in tasks {
                _ = await task.value
            }
            await Task.yield()
        }
    }

    func cancelAll() {
        let tasksToCancel = lock.withLock { state in
            state.isClosed = true
            let tasks = state.pendingTasks.map { $0.task }
            state.pendingTasks.removeAll()
            state.completedSegments.removeAll()
            return tasks
        }
        tasksToCancel.forEach { $0.cancel() }
    }
}

// MARK: - 3. MEETING SESSION RESULT
struct MeetingSessionResult {
    let title: String
    let originalTitle: String
    let calendarEventID: String?
    let startTime: Date
    let endTime: Date
    let durationSeconds: Double
    let rawTranscript: String
    let formattedNotes: String
    let retainedRecordingURL: URL?
    let retainedRecordingError: Error?
    let systemRecordingURL: URL?
    let templateSnapshot: MeetingTemplateSnapshot
    var visualContext: String? = nil
    var speakerRoutePrints: [SpeakerRoutePrints] = []
    /// The mode the recording started in.
    var captureMode: MeetingCaptureMode = .call
    /// Every stretch of the recording in one mode, on the meeting clock.
    var captureModeSegments: [MeetingCaptureModeSegment] = []
    /// The pauses of this session, nil when it had none. A merge with an earlier session keeps them.
    var pausedSession: MeetingPausedSession? = nil

    /// The ledger as stored, or nil when the meeting never switched.
    var captureModeSegmentsJSON: String? {
        MeetingCaptureModeTrace.jsonString(captureModeSegments)
    }
}

// MARK: - 4. MEETING SESSION RESULT EXTENSION
extension MeetingSessionResult {
    /// Returns a copy with transcript, notes, and optional timing overrides.
    /// Used by the resume-recording flow to persist the merged transcript while
    /// keeping the original meeting date and accumulating only recorded duration.
    /// Prints keep only the labels this session's own transcript shows, so they never land on an earlier session's label.
    func overriding(
        startTime newStartTime: Date? = nil,
        durationSeconds newDurationSeconds: Double? = nil,
        rawTranscript: String,
        formattedNotes: String,
        visualContext newVisualContext: String? = nil
    ) -> MeetingSessionResult {
        let resolvedStart = newStartTime ?? startTime
        let resolvedDuration = newDurationSeconds ?? durationSeconds
        return MeetingSessionResult(
            title: title,
            originalTitle: originalTitle,
            calendarEventID: calendarEventID,
            startTime: resolvedStart,
            endTime: endTime,
            durationSeconds: resolvedDuration,
            rawTranscript: rawTranscript,
            formattedNotes: formattedNotes,
            retainedRecordingURL: retainedRecordingURL,
            retainedRecordingError: retainedRecordingError,
            systemRecordingURL: systemRecordingURL,
            templateSnapshot: templateSnapshot,
            visualContext: newVisualContext ?? visualContext,
            speakerRoutePrints: SpeakerIdentityCapture.shownRoutes(speakerRoutePrints, in: self.rawTranscript),
            captureMode: captureMode,
            captureModeSegments: captureModeSegments,
            pausedSession: pausedSession
        )
    }
}

// MARK: - 5. MEETING PROCESSING STAGE
enum MeetingProcessingStage {
    case stoppingCapture
    case transcribingAudio
    case diarizingSpeakers
    case cleaningAudio
    case generatingTitle
    case summarizingNotes

    var allowsDictation: Bool {
        switch self {
        case .stoppingCapture, .transcribingAudio, .diarizingSpeakers, .cleaningAudio:
            false
        case .generatingTitle, .summarizingNotes:
            true
        }
    }
}

// MARK: - 6. MEETING TRANSCRIPT RECOVERY RESULT
private enum MeetingTranscriptRecoveryResult {
    case none
    case append([SpeechSegment])
    case replace([SpeechSegment])
}

// MARK: - 7. MEETING MIC DIARIZATION RESOLUTION
struct MeetingMicDiarizationResolution: Equatable {
    let captureMode: MeetingCaptureMode
    let storedSetting: Bool
    let diarizeMicrophone: Bool
    let appliedInPersonDefault: Bool

    /// In person meetings diarize the room mic by default for that meeting only.
    /// The stored global toggle stays exactly as the operator set it.
    static func resolve(storedToggle: Bool, captureMode: MeetingCaptureMode) -> MeetingMicDiarizationResolution {
        let appliedDefault = captureMode == .inPerson && !storedToggle
        return MeetingMicDiarizationResolution(
            captureMode: captureMode,
            storedSetting: storedToggle,
            diarizeMicrophone: storedToggle || captureMode == .inPerson,
            appliedInPersonDefault: appliedDefault
        )
    }
}

// MARK: - 8. MEETING SESSION
final class MeetingSession {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingSession")
    /// Temp directory of the whole-meeting mic track; swept at launch after a crash.
    /// Scoped to the app identity: dev lanes and production share `$TMPDIR`, and one
    /// app's launch sweep must not delete another app's track mid-meeting.
    static let micDiarizationDirectoryName =
        "transcriber-meeting-mic-diarization-\(Bundle.main.bundleIdentifier ?? "unknown")"
    /// Temp directories for the raw meeting audio chunks and repaired speech slices, scoped to
    /// the app identity like the diarization track so app variants never share a sweep target.
    static let micChunkDirectoryName =
        "transcriber-meeting-mic-chunks-\(Bundle.main.bundleIdentifier ?? "unknown")"
    static let systemChunkDirectoryName =
        "transcriber-meeting-system-chunks-\(Bundle.main.bundleIdentifier ?? "unknown")"
    static let micRepairDirectoryName =
        "transcriber-meeting-mic-repair-\(Bundle.main.bundleIdentifier ?? "unknown")"
    /// Temp directories for the raw streaming microphone and its app-scoped fallback recorders.
    static let streamingMicDirectoryName = "transcriber-meeting-mic"
    static let audioQueueMicDirectoryName = "transcriber-meeting-mic-audioqueue"
    static let appScopedFallbackMicDirectoryName = "transcriber-meeting-mic-app-scoped-fallback"

    private let title: String
    private let calendarEventID: String?
    private let backendLock = OSAllocatedUnfairLock(initialState: BackendOption.whisper)
    private let runtime: RuntimePaths
    private let config: AppConfig
    private let micDiarizationDefaultApplied: Bool
    private let templateSnapshot: MeetingTemplateSnapshot
    private let transcriptionCoordinator: TranscriptionCoordinator
    private let systemAudioRecorder: SystemAudioCapturing
    private let captureLifecycle: MeetingCaptureLifecycle
    private let discardCleanup = OSAllocatedUnfairLock<Task<Void, Never>?>(initialState: nil)
    /// One-shot: a repeated start must not reset timing, recorders or AEC of the
    /// running pipeline (mic turns would restart at zero against the diarization track).
    private let startClaimed = OSAllocatedUnfairLock(initialState: false)
    var capturePhase: MeetingCapturePhase { captureLifecycle.phase }
    var captureStatus: MeetingCaptureStatus { captureLifecycle.status }
    /// What the start waits for and how the call side stands. Install before start.
    var onCaptureStatusChanged: ((MeetingCaptureStatus) -> Void)? {
        get { captureLifecycle.onStatusChanged }
        set { captureLifecycle.onStatusChanged = newValue }
    }
    func retrySystemAudio() { captureLifecycle.retrySystemAudio() }
    func beginStoppingCapture() { captureLifecycle.requestStop() }
    private let neuralAec: MeetingNeuralAec
    private let microphoneExclusions = MeetingMicrophoneExclusions()
    private let microphoneClock: () -> Int64

    func beginMicrophoneExclusion(at frame: Int64? = nil) -> UUID {
        microphoneExclusions.begin(at: frame ?? microphoneClock())
    }

    func endMicrophoneExclusion(_ token: UUID, at frame: Int64? = nil) {
        microphoneExclusions.end(token, at: frame ?? microphoneClock())
    }
    private let inputObservationQueue = DispatchQueue(label: "com.skilled.transcriber.meeting-input-controls")
    private let inputMuted = OSAllocatedUnfairLock<Bool?>(initialState: nil)
    private let inputObserver: CoreAudioMicrophoneActivityObserver

    /// Route-aware mic recorder with real-time 16 kHz mono PCM access.
    private var meetingMicRecorder: MeetingMicRecording
    private var rawMicChunkRecorder: PCMChunkRecorder?
    /// Whole-meeting cleaned mic track for in-room speaker diarization. Fed by
    /// the same funnel as the mic chunks, so its timeline matches mic segments.
    private var micDiarizationRecorder: PCMChunkRecorder?
    /// Why the opt-in mic track was never recorded, for diagnostics.
    private var micDiarizationSetupError: Error?
    /// What this meeting records and every switch it made, on the meeting clock.
    private let captureTrace: OSAllocatedUnfairLock<MeetingCaptureModeTrace>
    /// Where on the recorded clock the running stretch of call audio began. Nil while the meeting
    /// records in person or its call tap has not joined yet. The first call audio after an
    /// in-person stretch takes the place the microphone is at. A tap that opened late takes its
    /// place from host time.
    private var systemAudioStart: TimeInterval?
    /// True while the call tap has delivered nothing yet: it opened late or was refused at the
    /// start of a Live meeting, or the meeting records in person or switched modes and the tap is
    /// not open yet. Pipeline queue only, like the ones below.
    private var systemTrackIsAbsent = false
    /// True when the absence comes from a tap that opened late at the start. Its first sound then
    /// takes its place from host time. Any other absence puts it where the microphone is.
    private var systemTrackOpenedLate = false
    /// Whether the call tap delivered anything in this recording.
    private var systemTrackHasJoined = false
    /// Microphone samples of this recording so far, and the host frame at which the last ended.
    /// Together they place a late call tap on the recording. A pause drops the host frame.
    private var microphoneFrameCount: Int64 = 0
    private var microphoneEndFrame: Int64?
    /// Call time that passed before the tap opened. The system file starts that much later, so
    /// Stop puts the silence in front of it and every later step reads one clock.
    private var systemTrackLeadIn: TimeInterval = 0
    /// Silence the recorder wrote into its file before a late call side joined.
    private var systemTrackLateGap = 0
    let screenRecordingSessionID = UUID()
    private var screenMicSpans = MeetingVideoAudioSpans()
    private var screenAudioSink: (@Sendable ([Int16], Bool, Int64) -> Void)?
    func flushScreenRecordingAudio() {
        chunkRotationQueue.sync { appendFlushedStreamingMicOnQueue() }
    }
    func setScreenAudioSink(_ sink: @escaping @Sendable ([Int16], Bool, Int64) -> Void) {
        chunkRotationQueue.sync { screenAudioSink = sink }
    }

    /// Where a recording the person may keep grows, so a crash cannot take it. Install before start.
    var recoverableRecording: RecoverableMeetingRecording?
    private var retainedRecordingWriter: MeetingRecordingWriter?
    private var retainedRecordingWriterError: Error?
    /// Finds the time the microphone was away, on chunkRotationQueue. A pause is not such a time.
    private var microphoneGap = MeetingCaptureGap()
    /// Recorded microphone samples since the last look at the free disk space.
    private var samplesSinceDiskCheck = 0
    /// VAD controller for speech-boundary chunk rotation
    private var vadController: StreamingVadController?
    private var systemVadController: StreamingVadController?
    private let micChunkCollector = MeetingChunkCollector()
    private let systemChunkCollector = MeetingChunkCollector()
    private let micChunkHealthTracker = MeetingTranscriptChunkHealthTracker()
    private let systemChunkHealthTracker = MeetingTranscriptChunkHealthTracker()
    private let systemStreamingCoverageIsComplete = OSAllocatedUnfairLock(initialState: true)
    private let micHealthTracker = MeetingMicHealthTracker()
    /// Pipeline queue only.
    private var microphoneArrival = MeetingMicrophoneArrival()
    private let micRecoveryCoordinator = MeetingMicRecoveryCoordinator()
    private let systemAudioWatchdog = MeetingSystemAudioWatchdog()
    private let chunkRotationQueue = DispatchQueue(label: "TranscriberNative.MeetingSession.chunkRotation")
    private var chunkTimingTracker = MeetingChunkTimingTracker()
    private var systemChunkTimingTracker = MeetingChunkTimingTracker()
    private var systemChunkRecorder: PCMChunkRecorder?
    var onProgress: ((MeetingProcessingStage) -> Void)?
    var onCaptureQuiesced: (() -> Void)? {
        get { captureLifecycle.onQuiesced }
        set { captureLifecycle.onQuiesced = newValue ?? {} }
    }
    var onCaptureShutdownTimedOut: (() -> Void)?
    /// A part of the capture is in trouble while the rest goes on. Can come from any queue.
    var onCaptureNotice: ((MeetingCaptureNotice) -> Void)?
    /// What the notice said is over.
    var onCaptureNoticeEnded: ((MeetingCaptureNotice) -> Void)?
    /// Whether the person was told that the call audio is gone. The next call audio takes it back.
    private let callAudioLost = OSAllocatedUnfairLock(initialState: false)
    private let diskSpaceIsLow = OSAllocatedUnfairLock(initialState: false)
    /// True once a write failure of this meeting reached the person, so no second track tells again.
    private let writeFailureSurfaced = OSAllocatedUnfairLock(initialState: false)
    /// Stands in for the disk in tests.
    var freeDiskSpace: () -> Int64? = { MeetingRecordingDiskSpace.availableBytes() }
    /// Writes the recording file. Stands in for a full disk in tests.
    var recordingWrite: WavRecordingFile.Write = { try $0.write(contentsOf: $1) }
    var onMicHealthChanged: ((MeetingMicHealthSnapshot) -> Void)?
    var onMicRouteHandoff: ((MeetingMicHandoffOutcome) -> Void)?
    var activeMicrophoneInputDeviceID: AudioObjectID? { meetingMicRecorder.activeInputDeviceID }
    /// Episode-level mic-health events: one degraded/recovered pair per actual
    /// degradation episode, or a single unrecovered event if the meeting ends
    /// while degraded. Feed telemetry here; keep per-snapshot UI updates on
    /// onMicHealthChanged.
    var onMicHealthEpisode: ((MeetingMicHealthEpisodeEvent) -> Void)?
    /// Fired at most once per meeting when confirmed degradation is classified
    /// as user-muted input (no recovery episode is opened in that case).
    var onMicHealthUserMuted: (() -> Void)?
    /// Episode-level system-audio (tap) health events: degraded after positive
    /// recorder failure evidence, recovered when capture resumes, unrecovered
    /// if the meeting ends dead.
    var onSystemAudioHealthEpisode: ((MeetingSystemAudioHealthEvent) -> Void)?
    var manualNotesProvider: (() async -> String?)?
    var participantNamesProvider: (() async -> [String])?
    var liveTitleProvider: (() async -> String?)?
    /// Formatted notes of the predecessor meeting when this session records a
    /// follow-up; injected into the summary prompt for action-item carry-forward.
    var previousMeetingNotes: String?
    var onChunkTranscribed: (([SpeechSegment], String) -> Void)?
    /// Display-only provisional name for the segments of one system chunk. Checkpoints and the
    /// saved transcript never receive it.
    var onProvisionalSpeaker: (([SpeechSegment], String) -> Void)?
    /// People known by voice, read once at start when live names are on.
    var liveSpeakerPeopleProvider: (@Sendable () async -> LiveSpeakerPeople)?
    /// Names the speakers before the summary is written. It stores nothing, so the
    /// save step stores the prints once the meeting is saved.
    var speakerNamingProvider: ((String, [SpeakerRoutePrints]) async -> SpeakerStopNaming.Outcome)?
    /// True when the caller writes this stop's summary, as the resume join does.
    var summaryLeftToCaller: (() async -> Bool)?
    /// True once the person discarded this stop while it processes. The stop asks before each
    /// step that saves audio or sends meeting content out, and throws instead of going on.
    var shouldAbandonStop: (() async -> Bool)?
    private var liveSpeakerNaming: Task<LiveSpeakerNaming, Never>?
    /// Display-only streaming partial for a source ("You"/"Others", tail text).
    /// Empty text clears the source's tail. Called on a background thread.
    var onPartialTranscript: ((String, String) -> Void)?
    /// Lock-guarded because sessions are installed by an async model-loading
    /// task, fed on chunkRotationQueue, and committed by chunk-completion tasks.
    /// `isShutDown` closes the async-setup race with meeting teardown.
    private struct PartialSessionsStorage {
        var mic: MeetingStreamingPartialSession?
        var system: MeetingStreamingPartialSession?
        var isShutDown = false
    }
    /// The live model can change while the meeting runs, so it is not read from `config`.
    /// `generation` tells a finished engine load whether its pick is still the current one.
    private struct LiveModelState {
        var model: MeetingLiveModel
        var mistral: MistralRealtimeConfiguration?
        var generation = 0
        var modelsUsed: Set<String> = []
    }
    private let liveModelState: OSAllocatedUnfairLock<LiveModelState>
    /// Keeps the whole recording in a temporary file even when recordings are not saved, so a
    /// final model picked during the meeting can still read it from the start.
    var keepsRecordingForFinalPass = false
    var mistralTransport: any MistralRealtimeTransport = MistralWebSocketTransport()
    /// Called once when a hosted live model drops out, with the model that took over.
    var onLiveModelFallback: ((_ from: MeetingLiveModel, _ to: MeetingLiveModel, _ error: Error) -> Void)?
    private let partialSessionsStorage = OSAllocatedUnfairLock(initialState: PartialSessionsStorage())
    private let screenContextCollector = MeetingScreenContextCollector()
    private var diagnostics: MeetingSessionDiagnostics?

    /// The power of what the meeting records, for every surface that shows it being recorded: the
    /// louder of the microphone and the call audio, so a quiet person in a talking call reads as heard.
    func currentPower() -> Float {
        if isPaused {
            return -160
        }
        let call = captureMode.usesSystemAudio ? systemAudioLevel.decibels() : -160
        return max(microphonePower(), call)
    }

    private let systemAudioLevel = MeetingSystemAudioLevel()

    private func microphonePower() -> Float {
        guard let lastCallback = micHealthTracker.snapshot().lastRawMicCallbackAt,
              Date().timeIntervalSince(lastCallback) < 1 else { return -160 }
        return meetingMicRecorder.currentPower()
    }

    private(set) var startTime: Date? {
        didSet {
            let clock = startTime.map { MeetingRecordedTime(startedAt: $0) }
            recordedClock.withLock { $0 = clock }
        }
    }
    private let recordedClock = OSAllocatedUnfairLock<MeetingRecordedTime?>(initialState: nil)
    private struct PauseTrace {
        var pauses: [MeetingPause] = []
        var open: (at: TimeInterval, since: Date)?
    }
    private let pauseTrace = OSAllocatedUnfairLock(initialState: PauseTrace())
    /// The time on the wall. A test sets it, so a pause takes minutes without waiting for them.
    var wallClock: () -> Date = { Date() }
    /// The pauses that have ended, on the clock the chunks count.
    var pauses: [MeetingPause] { pauseTrace.withLock { $0.pauses } }
    /// Called after every Resume, with the session as it stands.
    var onPauseRecorded: ((MeetingPausedSession) -> Void)?
    /// How long this session has recorded without its pauses, nil before it starts.
    var recordedTime: MeetingRecordedTime? { recordedClock.withLock { $0 } }
    var isRecording: Bool { capturePhase.isRecording }
    var isPaused: Bool { capturePhase == .paused }

    init(
        title: String,
        calendarEventID: String?,
        backend: BackendOption,
        runtime: RuntimePaths,
        config: AppConfig,
        templateSnapshot: MeetingTemplateSnapshot,
        transcriptionCoordinator: TranscriptionCoordinator,
        meetingMicRecorder: MeetingMicRecording = RouteAwareMeetingMicRecorder(),
        systemAudioCapture: SystemAudioCapturing? = nil,
        captureMode: MeetingCaptureMode = .call,
        aec: MeetingNeuralAec = MeetingNeuralAec(),
        isPermissionQuestionOpen: @escaping @Sendable () -> Bool = { false },
        microphoneClock: @escaping () -> Int64 = { MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time()) }
    ) {
        self.title = title
        self.calendarEventID = calendarEventID
        backendLock.withLock { $0 = backend }
        self.runtime = runtime
        let diarization = MeetingMicDiarizationResolution.resolve(
            storedToggle: config.diarizeMicrophoneAudio,
            captureMode: captureMode
        )
        var effectiveConfig = config
        effectiveConfig.diarizeMicrophoneAudio = diarization.diarizeMicrophone
        self.config = effectiveConfig
        self.liveModelState = OSAllocatedUnfairLock(initialState: LiveModelState(
            model: effectiveConfig.defaultMeetingLiveModel, mistral: effectiveConfig.mistralRealtimeConfiguration
        ))
        self.micDiarizationDefaultApplied = diarization.appliedInPersonDefault
        self.templateSnapshot = templateSnapshot
        self.transcriptionCoordinator = transcriptionCoordinator
        self.meetingMicRecorder = meetingMicRecorder
        self.neuralAec = aec
        self.microphoneClock = microphoneClock
        if let systemAudioCapture {
            self.systemAudioRecorder = systemAudioCapture
        } else if config.useCoreAudioTap {
            self.systemAudioRecorder = CoreAudioSystemRecorder()
        } else {
            self.systemAudioRecorder = SystemAudioRecorder()
        }
        inputObserver = CoreAudioMicrophoneActivityObserver(queue: inputObservationQueue, observesMute: true)
        captureTrace = OSAllocatedUnfairLock(initialState: MeetingCaptureModeTrace(mode: captureMode))
        captureLifecycle = MeetingCaptureLifecycle(microphone: meetingMicRecorder, systemAudio: systemAudioRecorder,
            microphoneClock: microphoneClock, includeSystemAudio: captureMode.usesSystemAudio,
            isQuestionOpen: isPermissionQuestionOpen)
        captureLifecycle.onSystemAudioLate = { [weak self] in
            guard let self else { return }
            chunkRotationQueue.sync { self.markSystemTrackAbsentOnQueue(openedLate: true) }
        }
        captureLifecycle.onSystemAudioOpening = { [weak self] in self?.attachSystemAudio() }
        micRecoveryCoordinator.recoveryRequest = { [weak meetingMicRecorder] trigger in
            guard let meetingMicRecorder else { return .unavailable }
            return meetingMicRecorder.requestHealthRecovery(trigger)
        }
        // Recovery handoffs mid-transition reliably fail their first-buffer
        // window; defer them until the daemon settles (same signal the tap
        // watchdog uses — BT transitions move input and output together).
        micRecoveryCoordinator.isRouteSettling = { [weak systemAudioRecorder] in
            systemAudioRecorder?.isRouteSettling ?? false
        }
        micRecoveryCoordinator.onEpisodeEvent = { [weak self] event in
            self?.onMicHealthEpisode?(event)
        }
        micRecoveryCoordinator.isInputMuted = { [weak self] in
            self?.inputMuted.withLock { $0 }
        }
        micRecoveryCoordinator.onUserMuted = { [weak self] in
            self?.onMicHealthUserMuted?()
        }
        micRecoveryCoordinator.contextProvider = { [weak meetingMicRecorder] in
            guard let snapshot = meetingMicRecorder?.diagnosticsSnapshot() else {
                return MeetingMicEpisodeContext()
            }
            return MeetingMicEpisodeContext(
                recorderKind: snapshot.recorderKind.rawValue,
                routeCategory: snapshot.route?.outputRouteKind,
                selectedInputResolved: snapshot.route?.selectedInputDeviceResolved
            )
        }
        meetingMicRecorder.onHandoffOutcome = { [weak self, weak micRecoveryCoordinator, weak systemAudioWatchdog] outcome in
            micRecoveryCoordinator?.noteHandoffOutcome(outcome)
            systemAudioWatchdog?.noteRouteChange()
            if outcome == .promoted {
                self?.micPartialSession()?.resetAfterSourceRestart()
            }
            self?.onMicRouteHandoff?(outcome)
        }
        systemAudioWatchdog.isCaptureActive = { [weak systemAudioRecorder] in
            guard let recorder = systemAudioRecorder else { return false }
            return recorder.isRecording
                && !recorder.isPaused
                && !recorder.isRebuilding
                && !recorder.captureIsDead
        }
        systemAudioWatchdog.isPaused = { [weak systemAudioRecorder] in
            systemAudioRecorder?.isPaused ?? false
        }
        systemAudioWatchdog.isRouteSettling = { [weak systemAudioRecorder] in
            systemAudioRecorder?.isRouteSettling ?? false
        }
        systemAudioWatchdog.lastMicCallbackAt = { [weak self] in
            self?.micHealthTracker.snapshot().lastRawMicCallbackAt
        }
        systemAudioWatchdog.recoveryRequest = { [weak self, weak systemAudioRecorder] reason in
            let started = systemAudioRecorder?.rebuildForHealthRecovery(reason: reason) ?? false
            if started {
                self?.systemPartialSession()?.resetAfterSourceRestart()
            }
            return started
        }
        systemAudioWatchdog.onMicBlindnessDegradation = { [weak self] reason in
            guard let self, let snapshot = self.micHealthTracker.noteRouteCallbackLoss() else { return }
            self.onMicHealthChanged?(snapshot)
            self.micRecoveryCoordinator.noteExternalDegradation(reason: reason)
        }
        systemAudioWatchdog.onEpisodeEvent = { [weak self] event in
            self?.noteCallAudioLost(event)
            self?.onSystemAudioHealthEpisode?(event)
        }
        systemAudioRecorder.onRouteChange = { [weak systemAudioWatchdog] in
            systemAudioWatchdog?.noteRouteChange()
        }
        systemAudioRecorder.onCaptureFailure = { [weak systemAudioWatchdog] error in
            systemAudioWatchdog?.noteCaptureFailure(reason: "rebuild_exhausted: \(error.localizedDescription)")
        }
    }

    func updateBackend(_ backend: BackendOption) {
        backendLock.withLock { $0 = backend }
        guard isRecording else { return }
        liveModelState.withLock { _ = $0.modelsUsed.insert(MeetingFinalModel.id(for: backend)) }
    }

    /// The model writing live text now.
    var liveModel: MeetingLiveModel { liveModelState.withLock { $0.model } }

    /// Every model that has written saved text in this recording so far.
    var modelsUsedWhileRecording: Set<String> { liveModelState.withLock { $0.modelsUsed } }

    /// Changes who writes live text. Before the start it only sets the pick. During a recording
    /// the new engines load first and then replace the old ones, and the recorder never notices.
    func setLiveModel(_ model: MeetingLiveModel, mistral: MistralRealtimeConfiguration?) {
        let changed = liveModelState.withLock { state -> Bool in
            state.mistral = mistral
            guard state.model != model else { return false }
            state.model = model
            state.generation += 1
            return true
        }
        guard changed, isRecording else { return }
        // A model that writes saved text counts once its engines took over, not while they load.
        if !model.producesFinalTranscript { noteModelUsed(model) }
        installLivePartials()
    }

    private func noteModelUsed(_ live: MeetingLiveModel) {
        let id = (live.unifiedFinalModel ?? .local(currentBackend())).id
        liveModelState.withLock { _ = $0.modelsUsed.insert(id) }
    }

    /// The model whose engines take the audio now. It trails `liveModel` while a pick loads.
    private var installedLiveModel: MeetingLiveModel {
        (micPartialSession() ?? systemPartialSession())?.backend.map { .backend($0) } ?? .off
    }

    func setPreferredMicrophoneInputDeviceID(_ deviceID: AudioObjectID?) {
        inputMuted.withLock { $0 = nil }
        inputObservationQueue.async { [inputObserver] in inputObserver.selectInput(deviceID) }
        meetingMicRecorder.preferredInputDeviceID = deviceID
    }

    private func currentBackend() -> BackendOption {
        backendLock.withLock { $0 }
    }

    func start() async throws {
        try Task.checkCancellation()
        guard !captureLifecycle.isEnding else { throw CancellationError() }
        let isFirstStart = startClaimed.withLock { claimed in
            defer { claimed = true }
            return !claimed && capturePhase == .preparing
        }
        guard isFirstStart else { throw CancellationError() }
        let inputDeviceID = meetingMicRecorder.preferredInputDeviceID
        inputObservationQueue.async { [inputObserver, inputMuted, captureLifecycle] in
            guard !captureLifecycle.isEnding else { return }
            inputObserver.onActivityChanged = { snapshot in
                inputMuted.withLock { $0 = snapshot.isMuted }
            }
            inputObserver.selectInput(inputDeviceID)
            inputObserver.start()
        }
        let vadManager = await transcriptionCoordinator.getVadManager()
        let now = Date()
        diagnostics = MeetingSessionDiagnostics(title: title, startedAt: now)
        liveSpeakerNaming = LiveSpeakerNaming.begin(config: config, people: liveSpeakerPeopleProvider)

        // AEC must be loaded before audio pipeline starts (streaming mode)
        await neuralAec.preload()

        try Task.checkCancellation()
        guard !captureLifecycle.isEnding else { throw CancellationError() }
        // The controller owns failure disposition; an explicit Stop may already
        // be saving this session when a cancelled startup continuation returns.
        try chunkRotationQueue.sync {
            guard !captureLifecycle.isEnding else { throw CancellationError() }
            startTime = now
            chunkTimingTracker.start()
            systemChunkTimingTracker.start()
            systemAudioStart = captureMode.usesSystemAudio ? 0 : nil
            captureTrace.withLock { $0.start(at: 0) }
            try prepareRealtimeAudioPipeline(vadManager: vadManager)
            setupRetainedRecordingWriterIfNeeded()
            checkDiskSpace()
        }
        try await captureLifecycle.start(onTimelineBegan: startMicrophoneTimeline)
        try Task.checkCancellation()
        guard !captureLifecycle.isEnding else { throw CancellationError() }
        // A start can wait for an answer. The meeting's clock begins with its audio.
        chunkRotationQueue.sync { startTime = Date() }
        watchMicrophoneArrival()
        if vadController != nil {
            fputs("[meeting] started with VAD-driven chunk rotation\n", stderr)
        } else {
            fputs("[meeting] VAD not available, using max-duration fallback only\n", stderr)
        }
        if config.enableScreenContext && CGPreflightScreenCaptureAccess() {
            // OCR screenshots are safe when using CoreAudio tap (no SCStream conflict)
            await screenContextCollector.startPeriodicCapture(useOCR: config.useCoreAudioTap)
        }
        noteModelUsed(liveModel)
        installLivePartials()
    }

    /// The mode this meeting records in now.
    var captureMode: MeetingCaptureMode { captureTrace.withLock { $0.mode } }

    static func microphoneBleedConfiguration(for config: AppConfig) -> BleedFilterConfiguration {
        config.microphoneBleedFilterConfiguration
    }

    /// What the meeting started as, plus every switch it made.
    var captureModeTrace: MeetingCaptureModeTrace { captureTrace.withLock { $0 } }

    /// Switches a live recording between the call and the room. Audio already
    /// captured stays where it is: the call tap pauses or resumes on its own
    /// buffer, and the ledger records the boundary on the recorded clock, which
    /// stands still in a pause like the chunks do. The mode stays as it was when
    /// the switch cannot be applied.
    @discardableResult
    func setCaptureMode(_ mode: MeetingCaptureMode) async -> Bool {
        guard capturePhase == .capturing || capturePhase == .paused else { return false }
        guard captureMode != mode else { return false }
        // Before the call audio opens or closes, so no level from the other mode is left over.
        systemAudioLevel.reset()
        if mode.usesSystemAudio {
            let applied = await captureLifecycle.setSystemAudioActive(true)
            guard applied else { return false }
            chunkRotationQueue.sync {
                if systemAudioStart == nil { closeMicrophoneGapOnQueue() }
                // Call audio can arrive before this runs. Then the stretch began there.
                let boundary = systemAudioStart ?? recordedSecondsOnQueue()
                captureTrace.withLock { $0.switchTo(.call, at: boundary) }
                // The tap is not open yet or hears nothing. Unless it opens late, its first sound
                // takes the place the microphone is at.
                if systemAudioStart == nil, !systemTrackHasJoined, captureLifecycle.status.systemAudio != .joined {
                    markSystemTrackAbsentOnQueue()
                }
            }
            systemPartialSession()?.resetAfterSourceRestart()
            return true
        }
        let applied = await captureLifecycle.setSystemAudioActive(false)
        guard applied else { return false }
        chunkRotationQueue.sync {
            // Attribute the call audio captured so far to the call segment
            // before the tap goes quiet.
            rotateSystemChunkOnQueue(atPauseBoundary: true)
            closeMicrophoneGapOnQueue()
            closeSystemGapOnQueue(at: recordedSamplesOnQueue())
            systemAudioStart = nil
            endCallAudioNotice(recovered: false)
            let boundary = recordedSecondsOnQueue()
            captureTrace.withLock { $0.switchTo(.inPerson, at: boundary) }
        }
        return true
    }

    /// Recorded audio so far without its pauses. Every time in the meeting is on this clock.
    private func recordedSecondsOnQueue() -> TimeInterval {
        Double(recordedSamplesOnQueue()) / Double(MeetingChunkTimingTracker.sampleRate)
    }

    private func recordedSamplesOnQueue() -> Int64 {
        appendFlushedStreamingMicOnQueue()
        return max(chunkTimingTracker.endSampleIndex ?? 0, systemChunkTimingTracker.endSampleIndex ?? 0)
    }

    /// A gap is found when its source returns, and a pause starts that search over. So a side that is
    /// away or quiet when the pause comes goes on where the other one is, like in the recording. The
    /// chunks have been cut.
    private func closeGapsOnQueue() {
        let position = recordedSamplesOnQueue()
        if let end = chunkTimingTracker.endSampleIndex, end < position {
            let missing = Int(position - end)
            skip(missing, in: &chunkTimingTracker, of: rawMicChunkRecorder)
            micDiarizationRecorder?.appendSilence(frames: missing)
        }
        closeSystemGapOnQueue(at: position)
    }

    /// The file of the call audio has to be as long as the time the meeting recorded the call, or
    /// every later time in it maps to the wrong place in the meeting.
    private func closeSystemGapOnQueue(at position: Int64) {
        // A late call side has no place yet. Its first sound gives it one.
        guard !systemTrackIsAbsent else { return }
        let trace = captureTrace.withLock { $0 }
        guard systemAudioStart != nil || trace.mode.usesSystemAudio else { return }
        if systemAudioStart == nil {
            // No call audio came since the switch to Live meeting, so all of that stretch is missing.
            let start = trace.openSegmentStart ?? 0
            systemAudioStart = start
            systemChunkTimingTracker.advance(to: Int64((start * Double(MeetingChunkTimingTracker.sampleRate)).rounded()))
        }
        if let end = systemChunkTimingTracker.endSampleIndex, end < position {
            skip(Int(position - end), in: &systemChunkTimingTracker, of: systemChunkRecorder)
        }
        // Audio and gaps that come between the press on Pause and the pause of the recorder are in its
        // file and not on the clock here. So it gets the whole length, not what is missing here.
        let rate = Double(MeetingChunkTimingTracker.sampleRate)
        let stretchStart = (trace.mode.usesSystemAudio ? trace.openSegmentStart : systemAudioStart) ?? 0
        let earlierCall = trace.storedSegments.filter { $0.mode.usesSystemAudio }.reduce(0) { $0 + $1.duration }
        // What a late tap missed goes in front of its file at Stop, so it does not count as missing here.
        systemAudioRecorder.fillFile(to: Int(((earlierCall - stretchStart - systemTrackLeadIn) * rate).rounded()) + Int(position))
    }

    /// The first call audio after an in-person stretch: the chunk clock, the recording and the echo
    /// canceller all go on from where the microphone is. A tap that opened late at the start takes
    /// its place from host time instead. Returns false for a last buffer of a tap that was just
    /// switched off, which has no place left.
    private func admitSystemAudioOnQueue(atHostFrame hostFrame: Int64) -> Bool {
        guard systemAudioStart == nil else { return true }
        guard captureLifecycle.isSystemAudioActive else { return false }
        systemTrackHasJoined = true
        if systemTrackIsAbsent, systemTrackOpenedLate {
            joinSystemTrackOnQueue(atHostFrame: hostFrame)
            return true
        }
        // Any other absence, an in-person start or a mode switch, puts the first call audio where
        // the microphone is. The writer heard the call side was absent, so it joins here as well.
        let wasAbsent = systemTrackIsAbsent
        systemTrackIsAbsent = false
        systemTrackOpenedLate = false
        closeMicrophoneGapOnQueue()
        let start = recordedSecondsOnQueue()
        systemAudioStart = start
        let frame = Int64((start * Double(MeetingChunkTimingTracker.sampleRate)).rounded())
        retainedRecordingWriter?.joinSystem(atFrame: Int(frame))
        retainedRecordingWriter?.markPauseBoundary()
        neuralAec.resetForStreaming()
        screenMicSpans = .init()
        systemChunkTimingTracker.advance(to: frame)
        // A tap that opened some time after the switch missed that much of the call.
        if wasAbsent { noteSystemTrackLeadInOnQueue(before: start) }
        return true
    }

    /// The selected live model consumes the same cleaned mic and raw system
    /// streams as VAD. Final-capable backends reuse the durable chunk pipeline;
    /// recorded-audio transcription recovers missing streaming results.
    private func installLivePartials() {
        let (model, mistral, generation) = liveModelState.withLock { ($0.model, $0.mistral, $0.generation) }
        guard case .backend(let backend) = model else {
            stopStreamingPartials()
            return
        }
        guard backend.isDownloaded else {
            fputs("[meeting-partials] \(backend.label) not downloaded; using committed live captions only\n", stderr)
            stopStreamingPartials()
            return
        }
        let selectedBackend = currentBackend()
        if backend == .selectedModelBuffered,
           (!selectedBackend.supportsBufferedLiveTranscription || !selectedBackend.isDownloaded) {
            fputs("[meeting-partials] Selected meeting model unavailable for buffered captions; using committed live captions only\n", stderr)
            stopStreamingPartials()
            return
        }
        Task { [weak self] in
            guard let self else { return }
            do {
                let engines = try await MeetingLiveCaptionModelStore.makeEngines(
                    backend: backend,
                    nemotronPromptId: self.config.resolvedNemotron35Language.promptId,
                    appleSpeechLanguage: self.config.resolvedAppleSpeechLanguage,
                    bufferedSessionFactory: { [transcriptionCoordinator = self.transcriptionCoordinator,
                        whisperLanguage = self.config.resolvedWhisperLanguage,
                        parakeetLanguage = self.config.resolvedParakeetLanguage,
                        bodhanLanguage = self.config.resolvedBodhanLanguage,
                        bodhanOutputMode = self.config.resolvedBodhanOutputMode] onUpdate, onFailure in
                        try transcriptionCoordinator.makeBufferedTranscriptionSession(
                            backend: selectedBackend,
                            whisperLanguage: whisperLanguage,
                            parakeetLanguage: parakeetLanguage,
                            bodhanLanguage: bodhanLanguage, bodhanOutputMode: bodhanOutputMode,
                            onUpdate: onUpdate,
                            onFailure: onFailure,
                            onDiagnostic: { event in
                                fputs("[meeting-partials] buffered_\(event)\n", stderr)
                            }
                        )
                    },
                    mistral: mistral,
                    mistralTransport: self.mistralTransport
                )
                await self.adoptLiveEngines(engines, backend: backend, generation: generation)
            } catch {
                fputs("[meeting-partials] \(backend.label) setup failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
                self.fallBackFromHostedLiveModel(generation: generation, error: error)
            }
        }
    }

    /// Hands both sources to freshly loaded engines, unless the meeting ended or another model
    /// was picked while they loaded.
    private func adoptLiveEngines(
        _ engines: (mic: MeetingStreamingPartialEngine, system: MeetingStreamingPartialEngine),
        backend: MeetingLiveCaptionBackend,
        generation: Int
    ) async {
        let mic = makePartialSession(engine: engines.mic, backend: backend, label: "You", generation: generation)
        let system = makePartialSession(engine: engines.system, backend: backend, label: "Others", generation: generation)
        await mic.connect()
        await system.connect()
        // The recorder's queue decides, so no audio buffer can fall between the two sets.
        let replaced = chunkRotationQueue.sync { () -> (MeetingStreamingPartialSession?, MeetingStreamingPartialSession?)? in
            guard isRecording, liveModelState.withLock({ $0.generation }) == generation else { return nil }
            if chunkTimingTracker.isAtChunkStart { mic.joinAtSegmentBoundary() }
            if systemChunkTimingTracker.isAtChunkStart { system.joinAtSegmentBoundary() }
            return partialSessionsStorage.withLock { storage in
                guard !storage.isShutDown else { return nil }
                defer { storage.mic = mic; storage.system = system }
                return (storage.mic, storage.system)
            }
        }
        guard let replaced else {
            mic.stop()
            system.stop()
            return
        }
        noteModelUsed(.backend(backend))
        replaced.0?.stop()
        replaced.1?.stop()
        if isPaused {
            mic.suspend()
            system.suspend()
        }
        fputs("[meeting-partials] \(backend.label) active for mic and system audio\n", stderr)
    }

    private func makePartialSession(
        engine: MeetingStreamingPartialEngine, backend: MeetingLiveCaptionBackend, label: String, generation: Int
    ) -> MeetingStreamingPartialSession {
        let session = MeetingStreamingPartialSession(engine: engine, label: label, backend: backend, startsAtSegmentBoundary: false)
        session.onPartialUpdate = { [weak self] text in self?.onPartialTranscript?(label, text) }
        session.onFailure = { [weak self] error in
            self?.fallBackFromHostedLiveModel(generation: generation, error: error)
        }
        return session
    }

    /// A hosted live model that drops out hands over to a local one. The generation check makes
    /// the first of the two sources to fail do it, so the person is told once.
    private func fallBackFromHostedLiveModel(generation: Int, error: Error) {
        let fallback = MeetingModelResolver.liveFallback(
            parakeetDownloaded: MeetingLiveCaptionBackend.parakeetRealtimeEOU.isDownloaded,
            finalModelSupportsPreview: currentBackend().supportsBufferedLiveTranscription && currentBackend().isDownloaded
        )
        let failed = liveModelState.withLock { state -> MeetingLiveModel? in
            guard state.generation == generation, state.model.isHosted else { return nil }
            defer { state.model = fallback; state.generation += 1 }
            return state.model
        }
        guard let failed, isRecording else { return }
        installLivePartials()
        onLiveModelFallback?(failed, fallback, error)
    }

    private func micPartialSession() -> MeetingStreamingPartialSession? {
        partialSessionsStorage.withLock { $0.mic }
    }

    private func systemPartialSession() -> MeetingStreamingPartialSession? {
        partialSessionsStorage.withLock { $0.system }
    }

    private func feedMicPartialSession(_ samples: [Float]) {
        micPartialSession()?.enqueue(samples)
    }

    private func feedSystemPartialSession(_ samples: [Float]) {
        systemPartialSession()?.enqueue(samples)
    }

    private func commitMicPartialSegment(id: UUID) {
        micPartialSession()?.commitSegment(id: id)
    }

    private func commitSystemPartialSegment(id: UUID) {
        systemPartialSession()?.commitSegment(id: id)
    }

    /// Chooses between the recorded text of a chunk and what its own live session wrote.
    func segmentsUsingStreamingTranscript(
        _ segments: [SpeechSegment],
        partialSession: MeetingStreamingPartialSession?,
        segmentID: UUID,
        start: TimeInterval,
        end: TimeInterval
    ) async -> [SpeechSegment] {
        // Apple chunks already chose their authoritative result before any batch work.
        guard let partialSession, partialSession.backend != .appleSpeech,
              partialSession.backend != .selectedModelBuffered else { return segments }
        if partialSession.backend?.producesFinalTranscript == true,
           let text = await partialSession.finalizedSegmentText(id: segmentID) {
            return [SpeechSegment(start: start, end: max(end, start + 0.1), text: text)]
        }
        guard segments.isEmpty else {
            noteModelUsed(.off)
            return segments
        }
        // Part of a sentence is better than none when the recorded audio gave nothing.
        guard let text = partialSession.pendingSegmentText(id: segmentID) else { return segments }
        return [SpeechSegment(start: start, end: max(end, start + 0.1), text: text)]
    }

    private func appleStreamingText(session: MeetingStreamingPartialSession?, id: UUID) async -> String? {
        guard let session, session.backend == .appleSpeech else { return nil }
        return await session.finalizedSegmentText(id: id)
    }

    /// nil requests recovery; a successfully finalized empty string represents silence.
    static func resolveChunkTranscript(
        timing: MeetingChunkTimingSnapshot,
        finalizedText: () async -> String?,
        recordedAudio: () async -> [SpeechSegment]
    ) async -> [SpeechSegment] {
        guard !Task.isCancelled else { return [] }
        if let text = await finalizedText() { return segmentsFromFinalizedText(text, timing: timing) }
        guard !Task.isCancelled else { return [] }
        return await recordedAudio()
    }

    static func segmentsFromFinalizedText(_ text: String, timing: MeetingChunkTimingSnapshot) -> [SpeechSegment] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        return [SpeechSegment(start: timing.startTimeSeconds,
            end: timing.startTimeSeconds + max(timing.durationSeconds, 0.1), text: text)]
    }

    private func suspendPartialSessions() {
        micPartialSession()?.suspend()
        systemPartialSession()?.suspend()
    }

    private func resumePartialSessions() {
        micPartialSession()?.resume()
        systemPartialSession()?.resume()
    }

    private func stopPartialSessions() {
        let sessions = partialSessionsStorage.withLock { s -> (MeetingStreamingPartialSession?, MeetingStreamingPartialSession?) in
            let taken = (s.mic, s.system)
            s.mic = nil
            s.system = nil
            s.isShutDown = true
            return taken
        }
        sessions.0?.stop()
        sessions.1?.stop()
    }

    /// Turns live text off for now. The meeting keeps the room to turn it on again.
    func stopStreamingPartials() {
        let sessions = partialSessionsStorage.withLock { storage -> (MeetingStreamingPartialSession?, MeetingStreamingPartialSession?) in
            defer { storage.mic = nil; storage.system = nil }
            return (storage.mic, storage.system)
        }
        sessions.0?.stop()
        sessions.1?.stop()
    }

    #if DEBUG
    // Exercise the actual session AEC/chunk/pause path without device access,
    // model downloads, or ASR requests. Only capture drivers and chunk ASR are
    // substituted; production pause/resume/discard and queue ordering are used.
    var testingConsumeChunk: ((String, URL, MeetingChunkTimingSnapshot) -> Void)?

    func testingStartCapture() async throws {
        do {
            try chunkRotationQueue.sync {
                startTime = Date()
                chunkTimingTracker.start()
                systemChunkTimingTracker.start()
                systemAudioStart = captureMode.usesSystemAudio ? 0 : nil
                captureTrace.withLock { $0.start(at: 0) }
                try prepareRealtimeAudioPipeline(vadManager: nil)
                retainedRecordingWriter = try makeRetainedRecordingWriter()
                if !captureMode.usesSystemAudio { markSystemTrackAbsentOnQueue() }
            }
            try await captureLifecycle.start(onTimelineBegan: startMicrophoneTimeline)
        } catch {
            // Do not leave partial recorders or their temp files behind.
            discard()
            throw error
        }
    }

    func testingWatchMicrophoneArrival() { watchMicrophoneArrival() }
    func testingCheckMicrophoneArrival(now: Date) {
        chunkRotationQueue.sync { checkMicrophoneArrivalOnQueue(now: now) }
    }

    func testingPipelineBarrier(_ inspect: () -> Void = {}) { chunkRotationQueue.sync(execute: inspect) }
    func testingEnqueuePipeline(_ operation: @escaping () -> Void) {
        chunkRotationQueue.async(execute: DispatchWorkItem(block: operation))
    }

    func testingInstallMicPartial(_ session: MeetingStreamingPartialSession) {
        partialSessionsStorage.withLock { $0.mic = session }
    }

    /// Seconds of silence that go in front of the call file at Stop.
    var testingSystemTrackLeadIn: TimeInterval { chunkRotationQueue.sync { systemTrackLeadIn } }
    /// The in-progress mic diarization track, while capture is running.
    var testingMicDiarizationFileURL: URL? { chunkRotationQueue.sync { micDiarizationRecorder?.currentFileURL } }

    /// Mic chunk, system chunk, retained recording and mic diarization track.
    func testingFinishCapture() async -> (URL?, URL?, URL?, URL?) {
        let result = await captureLifecycle.stop()
        testingSystemTrack = result.systemAudio.flatMap { url in
            alignSystemTrack(url)
            return try? Data(contentsOf: url)
        }
        for url in [result.microphone, result.systemAudio].compactMap({ $0 }) {
            try? FileManager.default.removeItem(at: url)
        }
        return chunkRotationQueue.sync {
            captureLifecycle.finishMicrophoneDelivery()
            appendFlushedStreamingMicOnQueue()
            let urls = (rawMicChunkRecorder?.stop(), systemChunkRecorder?.stop(), retainedRecordingWriter?.stop(),
                        micDiarizationRecorder?.stop())
            rawMicChunkRecorder = nil; systemChunkRecorder = nil; retainedRecordingWriter = nil
            micDiarizationRecorder = nil
            return urls
        }
    }

    var testingMicrophoneFrameCount: Int64 { chunkRotationQueue.sync { microphoneFrameCount } }

    /// The whole system file as Stop hands it to the diarizer and the repair pass.
    private(set) var testingSystemTrack: Data?

    func testingWaitForDiscard() async { await discardCleanup.withLock { $0 }?.value }

    /// The chunk WAV files the stop will finalize, so a test can prove a discarded stop removes them.
    var testingChunkFileURLs: [URL] {
        chunkRotationQueue.sync {
            [rawMicChunkRecorder?.currentFileURL, systemChunkRecorder?.currentFileURL].compactMap { $0 }
        }
    }
    #endif

    func pause() {
        // Before the devices stop, which can take a while.
        let pausedAt = microphoneClock()
        let pausedSince = wallClock()
        let shouldPause = captureLifecycle.setPaused(true) { [weak self] in
            guard let self else { return }
            self.chunkRotationQueue.sync {
                guard self.captureLifecycle.isMicrophoneDeliveryOpen else { return }
                self.appendFlushedStreamingMicOnQueue()
                self.rotateChunkOnQueue(atPauseBoundary: true)
                self.rotateSystemChunkOnQueue(atPauseBoundary: true)
                self.closeMicrophoneGapOnQueue(at: pausedAt)
                self.closeGapsOnQueue()
                // Both chunks go on from here, so the first line after the pause starts at this second.
                let recorded = self.recordedSecondsOnQueue()
                self.pauseTrace.withLock { $0.open = (at: recorded, since: pausedSince) }
                self.retainedRecordingWriter?.markPauseBoundary()
                self.neuralAec.resetForStreaming()
                self.screenMicSpans = .init()
                self.microphoneGap.restart()
                self.microphoneEndFrame = nil
                self.suspendPartialSessions()
            }
        }
        guard shouldPause else { return }
        systemAudioLevel.reset()
        recordedClock.withLock { $0?.setPaused(true, at: Date()) }
        systemAudioWatchdog.suspendVerification()

        Task { await screenContextCollector.setPaused(true) }
        fputs("[meeting] recording paused\n", stderr)
    }

    func resume() {
        let shouldResume = captureLifecycle.setPaused(false) { [weak self] in
            self?.chunkRotationQueue.sync {
                guard self?.captureLifecycle.isMicrophoneDeliveryOpen == true else { return }
                self?.closePauseOnQueue()
                self?.resumePartialSessions()
                self?.restartMicrophoneArrivalOnQueue()
            }
            self?.beginMicrophoneTimeline()
        }
        guard shouldResume else { return }
        recordedClock.withLock { $0?.setPaused(false, at: Date()) }

        systemAudioWatchdog.noteRouteChange()
        Task { await screenContextCollector.setPaused(false) }
        fputs("[meeting] recording resumed\n", stderr)
    }

    /// The microphone is due from this moment on, so the pause ends here on the clock as well.
    private func closePauseOnQueue() {
        let resumedAt = wallClock()
        let ended = pauseTrace.withLock { trace -> [MeetingPause]? in
            guard let open = trace.open else { return nil }
            trace.open = nil
            trace.pauses.append(MeetingPause(at: open.at, seconds: resumedAt.timeIntervalSince(open.since)))
            return trace.pauses
        }
        guard let pauses = ended, let startTime else { return }
        onPauseRecorded?(MeetingPausedSession(start: startTime, pauses: pauses))
    }

    /// Throws when the person discarded this stop while it processes, after deleting the temporary
    /// audio this stop still holds. Files the stop's own defer blocks own are left to them.
    private func abandonStopIfRequested(removing urls: [URL?]) async throws {
        guard let shouldAbandonStop, await shouldAbandonStop() else { return }
        for url in urls.compactMap({ $0 }) {
            MeetingRecordingRecoveryReference.discard(url)
        }
        micChunkCollector.cancelAll()
        systemChunkCollector.cancelAll()
        _ = await screenContextCollector.stopAndDrain()
        fputs("[meeting] stop abandoned: discarded during processing\n", stderr)
        throw MeetingLifecycleError.discardedDuringProcessing
    }

    /// Ends the capture because the app quits. The recording is closed and stays beside its reference, so
    /// the next launch finds it as it does after a crash. It does not wait for the audio device.
    func endKeepingRecording() async {
        captureLifecycle.finishMicrophoneDelivery()
        _ = captureLifecycle.requestStop()
        await Task.detached { [self] in discardPipeline(keepingRecording: true) }.value
    }

    /// Abandon the recording — stop everything, delete temp files, don't transcribe.
    func discard() {
        captureLifecycle.finishMicrophoneDelivery()
        let shutdown = captureLifecycle.requestStop()
        discardCleanup.withLock { cleanup in
            guard cleanup == nil else { return }
            cleanup = Task.detached { [self] in
                discardPipeline()
                let result = await shutdown.value
                for url in [result.microphone, result.systemAudio].compactMap({ $0 }) {
                    try? FileManager.default.removeItem(at: url)
                }
                if result.timedOut { onCaptureShutdownTimedOut?() }
            }
        }
    }

    private func discardPipeline(keepingRecording: Bool = false) {
        Task { await screenContextCollector.stopAndDrain() }
        let (rawRecorder, systemRecorder, micDiarizationRecorder) = chunkRotationQueue.sync {
            () -> (PCMChunkRecorder?, PCMChunkRecorder?, PCMChunkRecorder?) in
            chunkTimingTracker.discard()
            systemChunkTimingTracker.discard()
            let rawRecorder = rawMicChunkRecorder
            let systemRecorder = systemChunkRecorder
            let micDiarizationRecorder = self.micDiarizationRecorder
            rawMicChunkRecorder = nil
            systemChunkRecorder = nil
            self.micDiarizationRecorder = nil
            return (rawRecorder, systemRecorder, micDiarizationRecorder)
        }
        // Same contract as stop(): the queue barrier above drains pending
        // sample callbacks; only then is episode state final.
        micRecoveryCoordinator.finishMeeting()
        stopSystemAudioWatchdog()
        stopPartialSessions()
        vadController?.stop()
        vadController = nil
        systemVadController?.stop()
        systemVadController = nil
        if keepingRecording {
            _ = retainedRecordingWriter?.stopRecording()
        } else {
            retainedRecordingWriter?.cancel()
        }
        retainedRecordingWriter = nil
        retainedRecordingWriterError = nil
        rawRecorder?.cancel()
        systemRecorder?.cancel()
        micDiarizationRecorder?.cancel()
        meetingMicRecorder.onRawPCMSamples = nil
        systemAudioRecorder.onPCMSamples = nil
        systemAudioRecorder.onRouteChange = nil
        micChunkCollector.cancelAll()
        systemChunkCollector.cancelAll()
        fputs(keepingRecording ? "[meeting] recording closed for the next launch\n" : "[meeting] recording discarded\n", stderr)
    }

    func stop(template: MeetingTemplateSnapshot? = nil, onRecordingReady: ((URL?, Error?) async -> Void)? = nil) async throws -> MeetingSessionResult {
        let selected = currentBackend()
        // The engines that heard the end decide, not a pick that was still loading.
        let stoppedLiveModel = installedLiveModel
        let finalBackend: BackendOption = stoppedLiveModel.producesFinalTranscript
            ? (stoppedLiveModel == .backend(.appleSpeech) ? .appleSpeechAnalyzer : .nemotron35Multilingual) : selected
        let analytics = AnalyticsAttempt(.meeting_transcription, fields: [.source: .live],
            model: .catalog(provider: finalBackend.backend, model: finalBackend.model))
        defer { analytics.finish(Task.isCancelled ? .cancelled : .failed) }
        let templateSnapshot = template ?? self.templateSnapshot
        onProgress?(.stoppingCapture)
        let shutdown = captureLifecycle.requestStop()
        let endTime = Date()
        stopSystemAudioWatchdog()
        // The mic driver drains its bounded processing queue before returning.
        // Keep its sink connected until then; finishing the chunk first would
        // lose accepted buffers whenever disk/conversion work was briefly delayed.
        let stoppedCapture = await shutdown.value
        var micSegments: [SpeechSegment] = []
        var systemSegments: [SpeechSegment] = []
        let usesStreamingFinalTranscript = stoppedLiveModel.producesFinalTranscript

        if !usesStreamingFinalTranscript {
            stopPartialSessions()
        }
        vadController?.stop()
        vadController = nil
        systemVadController?.stop()
        systemVadController = nil
        meetingMicRecorder.onRawPCMSamples = nil
        systemAudioRecorder.onPCMSamples = nil
        systemAudioRecorder.onRouteChange = nil
        var micDiarizationURL: URL?
        let (meetingStart, lastChunkTiming, lastRawMicURL, lastSystemChunkTiming, lastSystemChunkURL) = chunkRotationQueue.sync { () -> (Date, MeetingChunkTimingSnapshot?, URL?, MeetingChunkTimingSnapshot?, URL?) in
            captureLifecycle.finishMicrophoneDelivery()

            // Flush partial AEC frame before stopping chunk recorder
            appendFlushedStreamingMicOnQueue()

            let meetingStart = self.startTime ?? Date()
            let lastRawMicURL = rawMicChunkRecorder?.stop()
            let lastSystemChunkURL = systemChunkRecorder?.stop()
            rawMicChunkRecorder = nil
            systemChunkRecorder = nil
            micDiarizationURL = micDiarizationRecorder?.stop()
            micDiarizationRecorder = nil
            let recordedSeconds = recordedSecondsOnQueue()
            captureTrace.withLock { $0.finish(at: recordedSeconds) }
            let lastChunkTiming = chunkTimingTracker.finish()
            let lastSystemChunkTiming = systemChunkTimingTracker.finish()
            return (meetingStart, lastChunkTiming, lastRawMicURL, lastSystemChunkTiming, lastSystemChunkURL)
        }
        defer {
            if let micDiarizationURL {
                try? FileManager.default.removeItem(at: micDiarizationURL)
            }
        }
        // The chunkRotationQueue barrier above guarantees every sample callback
        // enqueued before teardown has been processed and that later callbacks
        // reject samples in the stopping phase. Only now is the coordinator's episode
        // state final; close any open degradation episode as unrecovered.
        micRecoveryCoordinator.finishMeeting()
        let retainedRecordingResult = retainedRecordingWriter?.stopRecording()
        retainedRecordingWriter = nil
        if let error = retainedRecordingResult?.error {
            retainedRecordingWriterError = error
        }
        let retainedRecordingURL = retainedRecordingResult?.recordingURL
        if stoppedCapture.timedOut {
            fputs("[meeting] capture shutdown deadline exceeded; preserving completed chunks while drivers retire\n", stderr)
            onCaptureShutdownTimedOut?()
        }
        onProgress?(.transcribingAudio)
        let rawStreamingMicURL = stoppedCapture.microphone
        let systemAudioURL = stoppedCapture.systemAudio
        if let systemAudioURL { alignSystemTrack(systemAudioURL) }
        defer {
            if let rawStreamingMicURL {
                try? FileManager.default.removeItem(at: rawStreamingMicURL)
            }
        }

        // A discard before this point means the retained audio and the final chunk files
        // are never saved or transcribed.
        let finalChunkURLs: [URL?] = [lastRawMicURL, lastSystemChunkURL]
        try await abandonStopIfRequested(removing: [retainedRecordingURL, systemAudioURL] + finalChunkURLs)
        // Persist retained audio before final ASR or summary work can fail.
        // Retention is best-effort and must not bypass ASR or session teardown.
        await onRecordingReady?(retainedRecordingURL, retainedRecordingWriterError)

        var micTailFinalized = false
        var systemTailFinalized = false
        if usesStreamingFinalTranscript {
            async let micRetirement: Void = micChunkCollector.waitUntilRetired()
            async let systemRetirement: Void = systemChunkCollector.waitUntilRetired()
            _ = await (micRetirement, systemRetirement)

            async let micTail = micPartialSession()?.finish()
            async let systemTail = systemPartialSession()?.finish()
            let (finalMicText, finalSystemText) = await (micTail, systemTail)
            micTailFinalized = finalMicText != nil
            systemTailFinalized = finalSystemText != nil
            if !systemTailFinalized { systemStreamingCoverageIsComplete.withLock { $0 = false } }
            if let finalMicText, let timing = lastChunkTiming {
                micSegments.append(contentsOf: Self.segmentsFromFinalizedText(finalMicText, timing: timing))
            }
            if let finalSystemText, let timing = lastSystemChunkTiming {
                systemSegments.append(contentsOf: Self.segmentsFromFinalizedText(finalSystemText, timing: timing))
            }
            stopPartialSessions()
        }

        // Recorded audio fills a tail the selected streaming backend could not finalize.
        if !micTailFinalized {
            let finalMicSegments = await transcribeMicChunk(
                rawURL: lastRawMicURL,
                chunkTiming: lastChunkTiming,
                isFinalChunk: true
            )
            micSegments.append(contentsOf: finalMicSegments)
        } else if let lastRawMicURL {
            try? FileManager.default.removeItem(at: lastRawMicURL)
        }

        if let lastSystemChunkURL {
            let chunkOffset = lastSystemChunkTiming?.startTimeSeconds ?? 0
            let chunkDuration = lastSystemChunkTiming?.durationSeconds ?? 0
            if !systemTailFinalized {
                fputs("[meeting] transcribing final system chunk (offset=\(String(format: "%.0f", chunkOffset))s)\n", stderr)
                do {
                    let result = try await transcriptionCoordinator.transcribeMeetingChunk(
                        at: lastSystemChunkURL,
                        backend: currentBackend(),
                        cohereLanguage: config.resolvedCohereLanguage,
                        bodhanLanguage: config.resolvedBodhanLanguage,
                        bodhanOutputMode: config.resolvedBodhanOutputMode,
                        whisperLanguage: config.resolvedWhisperLanguage,
                        parakeetLanguage: config.resolvedParakeetLanguage,
                        appleSpeechLanguage: config.resolvedAppleSpeechLanguage
                    )
                    let normalizedSegments = normalizeSystemTranscription(
                        result: result,
                        startTime: chunkOffset,
                        endTime: chunkOffset + max(chunkDuration, 0.1)
                    )
                    if normalizedSegments.isEmpty {
                        systemChunkHealthTracker.noteEmptyChunk()
                    } else {
                        systemChunkHealthTracker.noteSuccessfulChunk()
                    }
                    systemSegments.append(contentsOf: normalizedSegments)
                } catch {
                    systemChunkHealthTracker.noteFailedChunk()
                    fputs("[meeting] final system chunk transcription failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
                }
            }
            try? FileManager.default.removeItem(at: lastSystemChunkURL)
        }

        try await abandonStopIfRequested(removing: [retainedRecordingURL, systemAudioURL])
        var diarizationSegments: [TimedSpeakerSegment]?
        var systemSpeakerPrints: [String: SpeakerPrint] = [:]
        if let systemAudioURL {
            // Run speaker diarization on system audio (batch post-processing)
            do {
                let systemDiarization = try await transcriptionCoordinator.diarizeSystemAudioWithPrints(at: systemAudioURL)
                diarizationSegments = systemDiarization.map {
                    Self.diarizationOnMeetingClock($0.segments, trace: captureTrace.withLock { $0 })
                }
                systemSpeakerPrints = systemDiarization?.prints ?? [:]
            } catch {
                fputs("[meeting] system diarization failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
                MeetingSessionDiagnostics.recordSystemDiarizationFailure(error)
            }
        }

        // The purity count is logged against the final diarization, then every live name is dropped.
        await liveSpeakerNaming?.value.finish(segments: diarizationSegments?.map {
            (speakerID: $0.speakerId, start: Double($0.startTimeSeconds), end: Double($0.endTimeSeconds))
        })

        var micDiarizationSegments: [TimedSpeakerSegment]?
        var micDiarizationError = micDiarizationSetupError
        var micSpeakerPrints: [String: SpeakerPrint] = [:]
        if let micDiarizationURL {
            // In-person meetings: split the room mic into local speakers. Best-effort;
            // on failure the mic channel keeps its single "You" label.
            onProgress?(.diarizingSpeakers)
            do {
                let micDiarization = try await transcriptionCoordinator.diarizeRecordedAudioWithPrints(at: micDiarizationURL)
                let segments = micDiarization.segments
                micSpeakerPrints = micDiarization.prints
                let speakerCount = Set(segments.map(\.speakerId)).count
                fputs("[meeting] mic diarization complete: \(segments.count) segments, \(speakerCount) speakers\n", stderr)
                micDiarizationSegments = segments
            } catch {
                micDiarizationError = error
                fputs("[meeting] mic diarization failed, keeping single mic speaker: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            }
        }

        micSegments.append(contentsOf: await micChunkCollector.closeAndDrainSortedSegments())
        micSegments.sort { lhs, rhs in
            if lhs.start == rhs.start {
                return lhs.text < rhs.text
            }
            return lhs.start < rhs.start
        }

        systemSegments.append(contentsOf: await systemChunkCollector.closeAndDrainSortedSegments())
        systemSegments.sort { lhs, rhs in
            if lhs.start == rhs.start {
                return lhs.text < rhs.text
            }
            return lhs.start < rhs.start
        }

        if let systemAudioURL,
           Self.shouldAttemptSystemRecovery(
               usesStreamingFinalTranscript: usesStreamingFinalTranscript,
               hasSystemSegments: !systemSegments.isEmpty,
               hasCompleteStreamingCoverage: stoppedLiveModel == .backend(.appleSpeech)
                   && systemStreamingCoverageIsComplete.withLock { $0 }
           ) {
            let systemRecovery = await repairSystemSegmentsIfNeeded(
                existingSystemSegments: systemSegments,
                systemAudioURL: systemAudioURL,
                meetingStart: meetingStart,
                endTime: endTime
            )
            switch systemRecovery {
            case .none:
                break
            case .append(let repairedSystemSegments):
                systemSegments.append(contentsOf: repairedSystemSegments)
                systemSegments.sort { lhs, rhs in
                    if lhs.start == rhs.start {
                        return lhs.text < rhs.text
                    }
                    return lhs.start < rhs.start
                }
            case .replace(let fallbackSystemSegments):
                systemSegments = fallbackSystemSegments.sorted { lhs, rhs in
                    if lhs.start == rhs.start {
                        return lhs.text < rhs.text
                    }
                    return lhs.start < rhs.start
                }
            }
        }

        fputs("[meeting] \(micSegments.count) mic chunks transcribed during meeting\n", stderr)
        fputs("[meeting] \(systemSegments.count) system chunks transcribed during meeting\n", stderr)

        let reconciledTranscriptInputs = TranscriptReconciler.reconcile(
            micTurns: micSegments,
            systemSegments: systemSegments,
            diarizationSegments: diarizationSegments,
            micDiarizationSegments: micDiarizationSegments,
            bleedFilter: Self.microphoneBleedConfiguration(for: config)
        )
        let protectedTranscriptInputs = reconciledTranscriptInputs

        let mixedModels = usesStreamingFinalTranscript && (!micTailFinalized || (lastSystemChunkURL != nil && !systemTailFinalized))
        let analyticsModel = mixedModels ? AnalyticsModel.catalog(provider: "mixed", model: "mixed")
            : .catalog(provider: finalBackend.backend, model: finalBackend.model)
        let transcriptHadFailures = micChunkHealthTracker.snapshot().failedChunkCount > 0
            || systemChunkHealthTracker.snapshot().failedChunkCount > 0
        let stitchedTranscript = TranscriptFormatter.merge(
            micSegments: protectedTranscriptInputs.micSegments,
            systemSegments: protectedTranscriptInputs.systemSegments,
            diarizationSegments: protectedTranscriptInputs.diarizationSegments,
            micDiarizationSegments: protectedTranscriptInputs.micDiarizationSegments,
            meetingStart: meetingStart,
            pauses: pauses
        )
        let vocabulary = MeetingVocabulary.apply(to: stitchedTranscript, customWords: config.customWords)
        let rawTranscript = vocabulary.text
        fputs("[meeting] custom words changed \(vocabulary.changedLineCount) transcript lines\n", stderr)

        let titleManualNotes = await manualNotesProvider?()
        let generatedTitle: String
        // The title may be written by the summary backend, so it waits on the same answer.
        try await abandonStopIfRequested(removing: [retainedRecordingURL, systemAudioURL])
        onProgress?(.generatingTitle)
        if let liveTitle = await userEditedLiveTitle() {
            generatedTitle = liveTitle
        } else if let calendarTitle = Self.calendarTitleCandidate(
            originalTitle: title,
            calendarEventID: calendarEventID
        ) {
            generatedTitle = calendarTitle
        } else if let autoTitle = await MeetingSummaryClient.generateTitle(
            transcript: rawTranscript,
            manualNotes: titleManualNotes,
            config: config
        ),
           !autoTitle.isEmpty {
            generatedTitle = autoTitle
        } else {
            generatedTitle = title
        }

        let visualContext = await screenContextCollector.stopAndDrain()
        Self.logger.info("visual context drained chars=\(visualContext.count) includedInPrompt=\(!visualContext.isEmpty) useOCR=\(self.config.useCoreAudioTap)")
        fputs("[meeting] visual context drained chars=\(visualContext.count) includedInPrompt=\(!visualContext.isEmpty) useOCR=\(config.useCoreAudioTap)\n", stderr)
        let speakerRoutePrints = [
            SpeakerRoutePrints(route: .system, prints: systemSpeakerPrints,
                               segments: protectedTranscriptInputs.diarizationSegments ?? []),
            SpeakerRoutePrints(route: .microphone, prints: micSpeakerPrints,
                               segments: protectedTranscriptInputs.micDiarizationSegments ?? []),
        ]
        // The gate that matters most: the summary is the step that sends the meeting's
        // content to the outside backend.
        try await abandonStopIfRequested(removing: [retainedRecordingURL, systemAudioURL])
        let callerWritesSummary = await summaryLeftToCaller?() ?? false
        let speakerNaming: SpeakerStopNaming.Outcome? = callerWritesSummary
            ? nil
            : await speakerNamingProvider?(rawTranscript, speakerRoutePrints)
        let summaryTranscript = speakerNaming?.summaryTranscript ?? rawTranscript
        onProgress?(.summarizingNotes)
        let formattedNotes: String
        if callerWritesSummary {
            // The caller joins this transcript with the earlier one and writes the summary there.
            analytics.finish(transcriptHadFailures ? .partial : .success, model: analyticsModel)
            formattedNotes = ""
        } else {
            let participantNames = await participantNamesProvider?() ?? []
            // Read notes last: edits made during title generation or screen-context drain
            // must participate in this request, not the earlier title snapshot.
            let manualNotes = await manualNotesProvider?()
            do {
                analytics.finish(transcriptHadFailures ? .partial : .success, model: analyticsModel)
                formattedNotes = try await MeetingSummaryClient.summarize(
                    transcript: summaryTranscript,
                    meetingTitle: generatedTitle,
                    config: config,
                    template: templateSnapshot,
                    existingNotes: nil,
                    manualNotesToRetain: manualNotes,
                    participantNames: participantNames,
                    visualContext: visualContext.isEmpty ? nil : visualContext,
                    previousMeetingNotes: previousMeetingNotes,
                    meetingStartDate: meetingStart
                )
            } catch {
                fputs("[meeting] summary generation failed: \(MeetingSummaryLog.category(for: error))\n", stderr)
                formattedNotes = MeetingSummaryClient.summaryFailureNotes(
                    transcript: rawTranscript,
                    meetingTitle: generatedTitle,
                    error: error,
                    manualNotes: manualNotes
                )
            }
        }

        diagnostics?.writeFinalReport(
            title: generatedTitle,
            startedAt: meetingStart,
            endedAt: endTime,
            rawTranscript: rawTranscript,
            rawMicURL: microphoneExclusions.hasExclusions ? nil : rawStreamingMicURL,
            systemAudioURL: systemAudioURL,
            systemCapture: (systemAudioRecorder as? SystemAudioDiagnosticsProviding)?.diagnosticsSnapshot,
            micRecorder: meetingMicRecorder.diagnosticsSnapshot(),
            micHealth: micHealthTracker.snapshot(),
            aec: neuralAec.diagnosticsSnapshot,
            micChunks: micChunkHealthTracker.snapshot(),
            systemChunks: systemChunkHealthTracker.snapshot(),
            diarizationSegments: protectedTranscriptInputs.diarizationSegments,
            micDiarization: config.diarizeMicrophoneAudio
                ? MeetingSessionDiagnostics.MicDiarizationStats(
                    rawSegments: micDiarizationSegments,
                    error: micDiarizationError
                )
                : nil,
            micDiarizationDefaultApplied: micDiarizationDefaultApplied,
            bleedFilter: MeetingSessionDiagnostics.BleedFilterStats(
                droppedSentences: reconciledTranscriptInputs.bleedFilter.droppedSentences,
                droppedWords: reconciledTranscriptInputs.bleedFilter.droppedWords,
                droppedCharacters: reconciledTranscriptInputs.bleedFilter.droppedCharacters
            ),
            protectedSystemSegmentCount: protectedTranscriptInputs.systemSegments.count
        )

        analytics.finish(transcriptHadFailures ? .partial : .success, model: analyticsModel)
        return MeetingSessionResult(
            title: generatedTitle,
            originalTitle: title,
            calendarEventID: calendarEventID,
            startTime: meetingStart,
            endTime: endTime,
            durationSeconds: recordedSeconds(until: endTime, startedAt: meetingStart),
            rawTranscript: rawTranscript,
            formattedNotes: formattedNotes,
            retainedRecordingURL: retainedRecordingURL,
            retainedRecordingError: retainedRecordingWriterError,
            systemRecordingURL: systemAudioURL,
            templateSnapshot: templateSnapshot,
            visualContext: visualContext.isEmpty ? nil : visualContext,
            speakerRoutePrints: speakerRoutePrints,
            captureMode: captureTrace.withLock { $0.initialMode },
            captureModeSegments: captureTrace.withLock { $0.storedSegments },
            pausedSession: pauses.isEmpty ? nil : MeetingPausedSession(start: meetingStart, end: endTime, pauses: pauses)
        )
    }

    /// Puts diarized system audio back on the meeting clock when the meeting
    /// recorded part of its call as an in-person stretch. Unswitched meetings
    /// pass through untouched.
    private static func diarizationOnMeetingClock(
        _ segments: [TimedSpeakerSegment],
        trace: MeetingCaptureModeTrace
    ) -> [TimedSpeakerSegment] {
        guard trace.storedSegments.contains(where: { $0.mode == .inPerson }) else { return segments }
        return segments.map { segment in
            let start = trace.meetingTime(forSystemTrack: Double(segment.startTimeSeconds))
            let end = max(trace.meetingTime(forSystemTrack: Double(segment.endTimeSeconds)), start + 0.1)
            return TimedSpeakerSegment(speakerId: segment.speakerId, embedding: segment.embedding,
                                       startTimeSeconds: Float(start), endTimeSeconds: Float(end),
                                       qualityScore: segment.qualityScore)
        }
    }

    /// Puts one time of the system file on the meeting clock. The file skips every in-person stretch.
    private static func meetingClock(_ time: TimeInterval, trace: MeetingCaptureModeTrace) -> TimeInterval {
        guard trace.storedSegments.contains(where: { $0.mode == .inPerson }) else { return time }
        return trace.meetingTime(forSystemTrack: time)
    }

    /// Speech found in the system file, at the time it was heard. It keeps its length, so a stretch
    /// that ends where the call stopped does not reach across the time in person.
    static func speechOnMeetingClock(_ speech: [VadSegment], trace: MeetingCaptureModeTrace) -> [VadSegment] {
        speech.map {
            let start = meetingClock($0.startTime, trace: trace)
            return VadSegment(startTime: start, endTime: start + $0.duration)
        }
    }

    /// Lines transcribed from the whole system file, at the time they were said.
    static func linesOnMeetingClock(_ lines: [SpeechSegment], trace: MeetingCaptureModeTrace) -> [SpeechSegment] {
        lines.map {
            let start = meetingClock($0.start, trace: trace)
            return SpeechSegment(start: start, end: start + max($0.end - $0.start, 0), text: $0.text)
        }
    }

    /// The lines of the whole system file with what was said after it broke off, on a full disk for
    /// example. Nil keeps the lines there are, because an empty answer is no better text.
    static func replacement(for existing: [SpeechSegment], with lines: [SpeechSegment], fileEnd: TimeInterval) -> [SpeechSegment]? {
        guard !lines.isEmpty else { return nil }
        // A line across the end counts for the side that holds most of it.
        return lines + existing.filter { ($0.start + $0.end) / 2 > fileEnd }
    }

    static func calendarTitleCandidate(originalTitle: String, calendarEventID: String?) -> String? {
        guard calendarEventID != nil else { return nil }
        guard !originalTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return originalTitle
    }

    static func shouldAttemptSystemRecovery(
        usesStreamingFinalTranscript: Bool,
        hasSystemSegments: Bool,
        hasCompleteStreamingCoverage: Bool = false
    ) -> Bool {
        !usesStreamingFinalTranscript || (!hasSystemSegments && !hasCompleteStreamingCoverage)
    }

    private func userEditedLiveTitle() async -> String? {
        guard let candidate = await liveTitleProvider?() else { return nil }
        let trimmedCandidate = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedOriginal = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCandidate.isEmpty else { return nil }
        guard trimmedCandidate != trimmedOriginal else { return nil }
        return trimmedCandidate
    }

    private func appendFlushedStreamingMicOnQueue() {
        let flushed = neuralAec.flushStreamingMic()
        appendCleanedMicSamplesOnQueue(flushed)
    }

    /// Called by VAD on speech boundaries or max-duration fallback.
    /// Rotates the streaming mic file and sends the completed chunk for transcription.
    private func rotateChunk() {
        chunkRotationQueue.async { [weak self] in
            self?.rotateChunkOnQueue()
        }
    }

    private func rotateChunkOnQueue(atPauseBoundary: Bool = false) {
        guard atPauseBoundary || captureLifecycle.acceptsLiveSamples else { return }
        appendFlushedStreamingMicOnQueue()
        // Without a new file the current one goes on, so its clock has to go on with it.
        guard let rawChunkURL = rawMicChunkRecorder?.rotateFile() else {
            // A file that took no sample at all was replaced, so its time is over.
            if rawMicChunkRecorder?.isAtFileStart == true { _ = chunkTimingTracker.rotate() }
            return
        }
        guard let chunkTiming = chunkTimingTracker.rotate() else {
            try? FileManager.default.removeItem(at: rawChunkURL)
            return
        }

        #if DEBUG
        if let testingConsumeChunk {
            testingConsumeChunk("mic", rawChunkURL, chunkTiming)
            try? FileManager.default.removeItem(at: rawChunkURL)
            return
        }
        #endif

        // Transcribe the completed chunk async
        let chunkOffset = chunkTiming.startTimeSeconds

        fputs("[meeting] rotating raw mic chunk at offset=\(String(format: "%.0f", chunkOffset))s\n", stderr)
        let segmentID = UUID()
        let partialSession = micPartialSession()
        partialSession?.markSegmentBoundary(id: segmentID)
        let task = Task { [weak self] () -> [SpeechSegment] in
            defer { try? FileManager.default.removeItem(at: rawChunkURL) }
            guard let self else { return [] }
            return await Self.resolveChunkTranscript(timing: chunkTiming, finalizedText: {
                await self.appleStreamingText(session: partialSession, id: segmentID)
            }, recordedAudio: {
                await self.transcribeMicChunk(rawURL: rawChunkURL, chunkTiming: chunkTiming, isFinalChunk: false)
            })
        }
        let (registered, retireID) = micChunkCollector.add(task, id: segmentID)
        if registered {
            // Bind this frozen prefix to the collector ID because chunk tasks
            // may finish out of submission order.
            Task { [weak self] in
                let segments = await task.value
                guard let self else { return }
                let resolvedSegments = await self.segmentsUsingStreamingTranscript(
                    segments,
                    partialSession: partialSession,
                    segmentID: retireID,
                    start: chunkOffset,
                    end: chunkOffset + max(chunkTiming.durationSeconds, 0.1)
                )
                guard self.micChunkCollector.retire(id: retireID, segments: resolvedSegments) else { return }
                self.commitMicPartialSegment(id: retireID)
                guard !resolvedSegments.isEmpty else { return }
                self.onChunkTranscribed?(resolvedSegments, "You")
            }
        } else {
            task.cancel()
            cleanupTemporaryChunkURLs(rawChunkURL)
        }
    }

    private func rotateSystemChunk() {
        chunkRotationQueue.async { [weak self] in
            self?.rotateSystemChunkOnQueue()
        }
    }

    private func rotateSystemChunkOnQueue(atPauseBoundary: Bool = false) {
        guard atPauseBoundary || captureLifecycle.acceptsLiveSamples else { return }
        guard let chunkURL = systemChunkRecorder?.rotateFile() else {
            if systemChunkRecorder?.isAtFileStart == true { _ = systemChunkTimingTracker.rotate() }
            return
        }
        guard let chunkTiming = systemChunkTimingTracker.rotate() else { return }

        #if DEBUG
        if let testingConsumeChunk {
            testingConsumeChunk("system", chunkURL, chunkTiming)
            try? FileManager.default.removeItem(at: chunkURL)
            return
        }
        #endif

        let chunkOffset = chunkTiming.startTimeSeconds
        let chunkDuration = chunkTiming.durationSeconds
        fputs("[meeting] rotating system chunk at offset=\(String(format: "%.0f", chunkOffset))s\n", stderr)
        let segmentID = UUID()
        let partialSession = systemPartialSession()
        partialSession?.markSegmentBoundary(id: segmentID)
        // With live names on, the naming task deletes the chunk file once it has embedded it.
        let liveNaming = liveSpeakerNaming
        let task = Task { [weak self] () -> [SpeechSegment] in
            defer {
                if liveNaming == nil { try? FileManager.default.removeItem(at: chunkURL) }
            }
            guard let self else { return [] }
            return await Self.resolveChunkTranscript(timing: chunkTiming, finalizedText: {
                await self.appleStreamingText(session: partialSession, id: segmentID)
            }, recordedAudio: {
                self.systemStreamingCoverageIsComplete.withLock { $0 = false }
                do {
                    let backend = self.currentBackend()
                    let result = try await self.transcriptionCoordinator.transcribeMeetingChunk(
                        at: chunkURL,
                        backend: backend,
                        cohereLanguage: config.resolvedCohereLanguage,
                        bodhanLanguage: config.resolvedBodhanLanguage,
                        bodhanOutputMode: config.resolvedBodhanOutputMode,
                        whisperLanguage: config.resolvedWhisperLanguage,
                        parakeetLanguage: config.resolvedParakeetLanguage,
                        appleSpeechLanguage: config.resolvedAppleSpeechLanguage
                    )
                    if !result.text.isEmpty {
                        fputs("[meeting] system chunk transcribed: \"\(result.text.count) characters...\"\n", stderr)
                        let normalizedSegments = self.normalizeSystemTranscription(
                            result: result,
                            startTime: chunkOffset,
                            endTime: chunkOffset + max(chunkDuration, 0.1)
                        )
                        if normalizedSegments.isEmpty {
                            self.systemChunkHealthTracker.noteEmptyChunk()
                        } else {
                            self.systemChunkHealthTracker.noteSuccessfulChunk()
                        }
                        return normalizedSegments
                    }
                    self.systemChunkHealthTracker.noteEmptyChunk()
                } catch {
                    self.systemChunkHealthTracker.noteFailedChunk()
                    fputs("[meeting] system chunk transcription failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
                }
                return []
            })
        }
        let liveName = liveNaming.map { naming in
            Task { [weak self] () -> String? in
                defer { try? FileManager.default.removeItem(at: chunkURL) }
                // Transcription goes first, so naming never delays a chunk.
                guard !(await task.value).isEmpty, let coordinator = self?.transcriptionCoordinator else { return nil }
                return await naming.value.nameChunk(
                    segmentIDs: [segmentID],
                    range: chunkOffset...(chunkOffset + max(chunkDuration, 0)),
                    embed: { try await coordinator.embedSpeakerAudio(at: chunkURL) }
                )
            }
        }
        let (registered, retireID) = systemChunkCollector.add(task, id: segmentID)
        if registered {
            Task { [weak self] in
                let segments = await task.value
                guard let self else { return }
                let resolvedSegments = await self.segmentsUsingStreamingTranscript(
                    segments,
                    partialSession: partialSession,
                    segmentID: retireID,
                    start: chunkOffset,
                    end: chunkOffset + max(chunkDuration, 0.1)
                )
                guard self.systemChunkCollector.retire(id: retireID, segments: resolvedSegments) else { return }
                self.commitSystemPartialSegment(id: retireID)
                guard !resolvedSegments.isEmpty else { return }
                await LiveSpeakerChunkRouting.deliver(
                    segments: resolvedSegments,
                    name: liveName,
                    onTranscribed: { self.onChunkTranscribed?($0, $1) },
                    onProvisional: { self.onProvisionalSpeaker?($0, $1) }
                )
            }
        } else {
            task.cancel()
        }
    }

    private func setupRetainedRecordingWriterIfNeeded() {
        retainedRecordingWriter = nil
        retainedRecordingWriterError = nil

        guard config.meetingRecordingSavePolicy != .never || keepsRecordingForFinalPass else { return }

        do {
            retainedRecordingWriter = try makeRetainedRecordingWriter()
        } catch {
            retainedRecordingWriterError = error
            noteRecordingStopped(error)
            fputs("[meeting] failed to prepare retained recording writer: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
        }
    }

    /// A person who never saves recordings has no recording to miss.
    private func noteRecordingStopped(_ error: Error) {
        guard config.meetingRecordingSavePolicy != .never else { return }
        surfaceWriteFailure(error)
    }

    /// A chunk track feeds live text and diarization, which run whatever the save policy says,
    /// so its failure tells through the same notice, once per meeting.
    private func noteChunkWriteFailure(_ error: Error) {
        surfaceWriteFailure(error)
    }

    /// Raises the one write-failure notice of this meeting. The kept recording tells when it
    /// exists, a chunk track otherwise, and a later track stays quiet.
    private func surfaceWriteFailure(_ error: Error) {
        let first = writeFailureSurfaced.withLock { surfaced -> Bool in
            guard !surfaced else { return false }
            surfaced = true
            return true
        }
        guard first else { return }
        onCaptureNotice?(error is WavRecordingFile.SizeLimitReached ? .recordingFull : .recordingStopped)
    }

    /// An episode opens only after the recorder used up its own rebuilds.
    private func noteCallAudioLost(_ event: MeetingSystemAudioHealthEvent) {
        guard event.kind == .degraded else { return }
        callAudioLost.withLock { $0 = true }
        onCaptureNotice?(.callAudioLost)
    }

    /// The next loss has to be told again, so the episode ends together with the notice.
    private func endCallAudioNotice(recovered: Bool) {
        guard callAudioLost.withLock({ $0 }) else { return }
        // A last block of a stream that ended is no sign that call audio is back.
        if recovered, systemAudioRecorder.captureIsDead { return }
        callAudioLost.withLock { $0 = false }
        systemAudioWatchdog.endEpisode(recovered: recovered)
        onCaptureNoticeEnded?(.callAudioLost)
    }

    /// Called on the audio queue and looks at the disk off it: the answer can take a while.
    func checkDiskSpace() {
        samplesSinceDiskCheck = 0
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self else { return }
            let available = freeDiskSpace()
            let (wasLow, isLow) = diskSpaceIsLow.withLock { low -> (Bool, Bool) in
                let before = low
                low = MeetingRecordingDiskSpace.isLow(available, wasLow: before)
                return (before, low)
            }
            if isLow { onCaptureNotice?(.lowDiskSpace) } else if wasLow { onCaptureNoticeEnded?(.lowDiskSpace) }
        }
    }

    private func makeRetainedRecordingWriter() throws -> MeetingRecordingWriter {
        let writer = try openRetainedRecordingWriter()
        writer.onWriteFailure = { [weak self] error in self?.noteRecordingStopped(error) }
        return writer
    }

    private func openRetainedRecordingWriter() throws -> MeetingRecordingWriter {
        // Under Never a recording is kept only for the final pass, and a crash may take it.
        guard let recoverableRecording, config.meetingRecordingSavePolicy != .never else {
            return try MeetingRecordingWriter(channels: 2, write: recordingWrite)
        }
        do {
            return try MeetingRecordingWriter(recoverable: recoverableRecording, channels: 2, write: recordingWrite)
        } catch {
            // A recording that a crash can still take is better than none.
            fputs("[meeting] recording is not crash safe: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            return try MeetingRecordingWriter(channels: 2, write: recordingWrite)
        }
    }

    /// Looks once a second whether the microphone of an in-person meeting still delivers. It reads
    /// a stored time and asks no device. The timer ends itself with the capture.
    private func watchMicrophoneArrival() {
        let timer = DispatchSource.makeTimerSource(queue: chunkRotationQueue)
        timer.schedule(deadline: .now() + 1, repeating: 1, leeway: .milliseconds(200))
        timer.setEventHandler { [weak self] in
            guard let self, !capturePhase.isEnding else {
                timer.cancel()
                return
            }
            checkMicrophoneArrivalOnQueue()
        }
        timer.resume()
    }

    private func restartMicrophoneArrivalOnQueue() {
        microphoneArrival.restart(lastBlockAt: micHealthTracker.snapshot().lastRawMicCallbackAt)
    }

    /// With call audio, arriving call samples and the tap's route events find a dead microphone.
    /// In the room neither exists, and an audio engine can stop without reporting anything. A call
    /// whose system audio is late or refused has neither until it joins.
    private func checkMicrophoneArrivalOnQueue(now: Date = Date()) {
        guard capturePhase == .capturing, systemTrackIsAbsent || !captureLifecycle.isSystemAudioActive else {
            restartMicrophoneArrivalOnQueue()
            return
        }
        let reason = "mic_callbacks_stopped_in_person"
        guard microphoneArrival.hasStopped(lastBlockAt: micHealthTracker.snapshot().lastRawMicCallbackAt),
              let snapshot = micHealthTracker.noteRouteCallbackLoss(reason: reason, now: now) else { return }
        onMicHealthChanged?(snapshot)
        if micRecoveryCoordinator.hasActiveEpisode {
            // Later attempts keep the coordinator's pause between them and its limit.
            micRecoveryCoordinator.process(snapshot)
        } else {
            micRecoveryCoordinator.noteExternalDegradation(reason: reason)
        }
    }

    private func setupMicDiarizationRecorderIfNeeded() {
        micDiarizationSetupError = nil
        // A repeated start while capture is active must keep the live track;
        // stop and discard clear the recorder, so a new meeting starts with nil.
        guard micDiarizationRecorder == nil, config.diarizeMicrophoneAudio else { return }
        do {
            micDiarizationRecorder = try makeChunkRecorder(directoryName: Self.micDiarizationDirectoryName)
        } catch {
            micDiarizationSetupError = error
            fputs("[meeting] failed to prepare mic diarization recorder: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
        }
    }

    private func stopSystemAudioWatchdog() {
        inputObservationQueue.async { [inputObserver] in inputObserver.stop() }
        systemAudioWatchdog.finishMeeting()
    }

    /// A chunk recorder whose write failure reaches the person through the meeting's one notice.
    private func makeChunkRecorder(directoryName: String) throws -> PCMChunkRecorder {
        let recorder = try PCMChunkRecorder(directoryName: directoryName, write: recordingWrite)
        recorder.onWriteFailure = { [weak self] error in self?.noteChunkWriteFailure(error) }
        return recorder
    }

    private func prepareRealtimeAudioPipeline(vadManager: VadManager?) throws {
        rawMicChunkRecorder = try makeChunkRecorder(directoryName: Self.micChunkDirectoryName)
        systemChunkRecorder = try makeChunkRecorder(directoryName: Self.systemChunkDirectoryName)
        setupMicDiarizationRecorderIfNeeded()
        configureRealtimeAudioCallbacks(vadManager: vadManager)
    }

    private func configureRealtimeAudioCallbacks(vadManager: VadManager?) {
        if let vadManager {
            let controller = StreamingVadController(vadManager: vadManager)
            controller.onChunkBoundary = { [weak self] in
                // Streaming VAD callbacks can arrive off-main; serialize chunk rotation explicitly.
                self?.chunkRotationQueue.async { [weak self] in
                    self?.rotateChunkOnQueue()
                }
            }
            controller.start()
            vadController = controller

            let systemController = StreamingVadController(vadManager: vadManager)
            systemController.onChunkBoundary = { [weak self] in
                // Streaming VAD callbacks can arrive off-main; serialize chunk rotation explicitly.
                self?.chunkRotationQueue.async { [weak self] in
                    self?.rotateSystemChunkOnQueue()
                }
            }
            systemController.start()
            systemVadController = systemController
        } else {
            vadController = nil
            systemVadController = nil
        }
        neuralAec.resetForStreaming()
        screenMicSpans = .init()
        microphoneGap.restart()
        microphoneFrameCount = 0
        microphoneEndFrame = nil
        systemTrackIsAbsent = false
        systemTrackOpenedLate = false
        systemTrackHasJoined = false
        systemTrackLeadIn = 0
        systemTrackLateGap = 0
        meetingMicRecorder.onRawPCMSamples = { [weak self] samples in
            self?.enqueueRealtimeMicSamples(samples)
        }
        attachSystemAudio()
    }

    /// Before every start of the tap, because a recorder drops its receiver when a start fails.
    private func attachSystemAudio() {
        systemAudioRecorder.onPCMSamples = { [weak self] samples in
            self?.systemAudioLevel.note(samples)
            self?.enqueueRealtimeSystemSamples(samples)
        }
        systemAudioRecorder.onCaptureGap = { [weak self] frames in
            self?.enqueueSystemGap(frames)
        }
    }

    private func enqueueRealtimeMicSamples(_ audio: MicrophoneCaptureAudio) {
        let rawSamples = audio.samples
        guard !rawSamples.isEmpty else { return }

        captureLifecycle.enqueueMicrophoneSamples(audio, on: chunkRotationQueue) { [weak self] in
            guard let self else { return }

            if self.capturePhase.acceptsSamples {
                let healthSnapshot = self.micHealthTracker.noteRawMicSamples(rawSamples)
                self.onMicHealthChanged?(healthSnapshot)
                self.micRecoveryCoordinator.process(healthSnapshot)
            }

            let missing = self.microphoneGap.frames(before: audio.startFrame, count: rawSamples.count)
            if missing > 0 { self.fillMicrophoneGapOnQueue(missing) }

            let floatSamples = self.microphoneExclusions.redact(audio).samples.map { Float($0) / 32767.0 }

            // AEC: clean mic using the host-time anchored system reference
            self.screenMicSpans.append(start: audio.startFrame, count: rawSamples.count)
            self.microphoneFrameCount += Int64(rawSamples.count)
            self.microphoneEndFrame = audio.endFrame
            let cleanedFloat = self.neuralAec.processStreamingMic(floatSamples, startFrame: Int(audio.startFrame))
            self.appendCleanedMicSamplesOnQueue(cleanedFloat)
        }
    }

    /// The microphone was away, during a change of device for example. The text before the gap closes
    /// first, then every track goes on where the new audio was said.
    private func fillMicrophoneGapOnQueue(_ frames: Int) {
        fputs("[meeting] filling a microphone gap of \(frames) frames\n", stderr)
        rotateChunkOnQueue(atPauseBoundary: true)
        microphoneFrameCount += Int64(frames)
        microphoneEndFrame = microphoneEndFrame.map { $0 + Int64(frames) }
        skip(frames, in: &chunkTimingTracker, of: rawMicChunkRecorder)
        micDiarizationRecorder?.appendSilence(frames: frames)
        retainedRecordingWriter?.appendGap(frames: frames, toMic: true)
        neuralAec.skipMicrophone(frames: frames)
    }

    /// Both sources run now. The call recorder starts first, so when it already delivered, the
    /// microphone is due since that moment and not since this one.
    private func startMicrophoneTimeline() {
        let frame = microphoneClock()
        chunkRotationQueue.async { [weak self] in self?.microphoneGap.beginIfNew(at: frame) }
    }

    /// The meeting counts again after a pause. A microphone that delivers later, because it is still
    /// away for example, then has a gap like the call audio has.
    private func beginMicrophoneTimeline() {
        let frame = microphoneClock()
        chunkRotationQueue.async { [weak self] in self?.microphoneGap.begin(at: frame) }
    }

    /// The microphone is away at this moment, and what follows takes its position from the recorded
    /// clock. The time it missed so far counts now, the rest when it comes back.
    private func closeMicrophoneGapOnQueue(at frame: Int64? = nil) {
        appendFlushedStreamingMicOnQueue()
        let missing = microphoneGap.close(at: frame ?? microphoneClock())
        if missing > 0 { fillMicrophoneGapOnQueue(missing) }
    }

    /// Call audio was away. The recorder has silence for it in its own file already.
    private func enqueueSystemGap(_ frames: Int) {
        captureLifecycle.enqueueSystemGap(frames, on: chunkRotationQueue) { [weak self] in
            guard let self else { return }
            if self.systemTrackIsAbsent { self.systemTrackLateGap += frames }
            // The first call audio after an in-person stretch takes its place from the microphone.
            guard self.systemAudioStart != nil else { return }
            self.rotateSystemChunkOnQueue(atPauseBoundary: true)
            self.skip(frames, in: &self.systemChunkTimingTracker, of: self.systemChunkRecorder)
            self.retainedRecordingWriter?.appendGap(frames: frames, toMic: false)
            self.neuralAec.skipSystemAudio(frames: frames)
        }
    }

    /// An empty chunk starts later. One that could not be cut, on a full disk, takes the silence.
    private func skip(_ frames: Int, in clock: inout MeetingChunkTimingTracker, of recorder: PCMChunkRecorder?) {
        if clock.isAtChunkStart, let end = clock.endSampleIndex {
            clock.advance(to: end + Int64(frames))
        } else {
            recorder?.appendSilence(frames: frames)
            clock.append(sampleCount: frames)
        }
    }

    private func enqueueRealtimeSystemSamples(_ samples: [Int16]) {
        guard !samples.isEmpty else { return }

        let screenStart = MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time()) - Int64(samples.count)
        let start = microphoneClock() - Int64(samples.count)
        captureLifecycle.enqueueSystemSamples(samples, on: chunkRotationQueue) { [weak self] in
            guard let self, self.admitSystemAudioOnQueue(atHostFrame: start) else { return }
            // At the start of a meeting this can come while the microphone is still starting.
            self.microphoneGap.beginIfNew(at: start)

            let healthSnapshot = self.micHealthTracker.noteSystemSamples(samples)
            self.onMicHealthChanged?(healthSnapshot)
            self.micRecoveryCoordinator.process(healthSnapshot)
            self.endCallAudioNotice(recovered: true)
            self.screenAudioSink?(samples, false, screenStart)
            self.retainedRecordingWriter?.appendSystem(samples)
            self.systemChunkRecorder?.append(samples)
            self.systemChunkTimingTracker.append(sampleCount: samples.count)

            let floatSamples = samples.map { Float($0) / 32767.0 }
            self.feedSystemPartialSession(floatSamples)
            self.neuralAec.feedSystemSamples(floatSamples, startFrame: Int(screenStart))
            let cleanedFloat = self.neuralAec.processStreamingMic([], startFrame: Int(screenStart))
            self.appendCleanedMicSamplesOnQueue(cleanedFloat)

            if let systemVadController = self.systemVadController {
                systemVadController.processAudio(floatSamples)
            }
        }
    }

    /// From here the recording goes to disk with silence on the call side instead of waiting for it.
    private func markSystemTrackAbsentOnQueue(openedLate: Bool = false) {
        systemTrackIsAbsent = true
        systemTrackOpenedLate = systemTrackOpenedLate || openedLate
        systemAudioStart = nil
        retainedRecordingWriter?.markSystemAbsent()
    }

    /// Puts the first call audio where it belongs on the microphone's clock. The echo canceller
    /// needs nothing here, because it anchors both sources on host time by itself.
    private func joinSystemTrackOnQueue(atHostFrame hostFrame: Int64) {
        systemTrackIsAbsent = false
        systemTrackOpenedLate = false
        let frame = max(0, microphoneFrameCount + (microphoneEndFrame.map { hostFrame - $0 } ?? 0))
        let offset = Double(frame) / Double(MeetingChunkTimingTracker.sampleRate)
        systemAudioStart = offset
        systemChunkTimingTracker.advance(to: frame)
        retainedRecordingWriter?.joinSystem(atFrame: Int(frame))
        noteSystemTrackLeadInOnQueue(before: offset)
        systemPartialSession()?.resetAfterSourceRestart()
    }

    /// How much of the call the file misses at its front, which is put there as silence at Stop.
    private func noteSystemTrackLeadInOnQueue(before offset: TimeInterval) {
        // The ledger already moves call audio past a stretch in the room, and the zeros the tap
        // gave before its first sound are in the file already, like the silence for a gap.
        let lateGap = Double(systemTrackLateGap) / Double(MeetingChunkTimingTracker.sampleRate)
        systemTrackLeadIn = max(0, captureTrace.withLock { $0.callDuration(before: offset) } - captureLifecycle.unheardSystemAudio - lateGap)
    }

    private func alignSystemTrack(_ url: URL) {
        let leadIn = chunkRotationQueue.sync { systemTrackLeadIn }
        guard leadIn > 0 else { return }
        do {
            try WavWriter.prependSilence(seconds: leadIn, to: url)
        } catch {
            fputs("[meeting] could not align late system audio: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
        }
    }

    private func appendCleanedMicSamplesOnQueue(_ cleanedFloat: [Float]) {
        guard !cleanedFloat.isEmpty else { return }
        samplesSinceDiskCheck += cleanedFloat.count
        if Double(samplesSinceDiskCheck) >= MeetingRecordingDiskSpace.checkInterval * Double(MeetingChunkTimingTracker.sampleRate) {
            checkDiskSpace()
        }
        // Single funnel for all AEC'd mic audio — the streaming partial tail
        // must consume exactly the stream the mic chunks record.
        let cleanedInt16 = cleanedFloat.map { sample -> Int16 in
            Int16(max(-1.0, min(1.0, sample)) * 32767)
        }
        // Retain the same mic stream as transcription, including delayed AEC
        // output and pause/stop flushes. Mixing raw mic here would duplicate
        // speaker playback already present in the system track.
        for block in screenMicSpans.consume(cleanedInt16) {
            let samples = microphoneExclusions.redact(.init(samples: block.samples,
                startFrame: block.start, admitted: true)).samples
            let sanitizedFloat = samples.map { Float($0) / 32767.0 }
            feedMicPartialSession(sanitizedFloat)
            vadController?.processAudio(sanitizedFloat)
            screenAudioSink?(samples, true, block.start)
            retainedRecordingWriter?.appendMic(samples)
            // In the room no call side comes that the microphone would have to wait for, and
            // audio that waits in memory is lost in a crash.
            if !captureLifecycle.isSystemAudioActive { retainedRecordingWriter?.markPauseBoundary() }
            rawMicChunkRecorder?.append(samples)
            micDiarizationRecorder?.append(samples)
            chunkTimingTracker.append(sampleCount: samples.count)
            diagnostics?.appendCleanedMicSamples(samples)
        }
    }

    private func transcribeMicChunk(
        rawURL: URL?,
        chunkTiming: MeetingChunkTimingSnapshot?,
        isFinalChunk: Bool
    ) async -> [SpeechSegment] {
        defer {
            cleanupTemporaryChunkURLs(rawURL)
        }

        guard let chunkTiming, let rawURL else { return [] }

        let chunkOffset = chunkTiming.startTimeSeconds
        let chunkDuration = chunkTiming.durationSeconds
        let logPrefix = isFinalChunk ? "[meeting] transcribing final mic chunk" : "[meeting] transcribing mic chunk"

        return await transcribeMicChunk(
            at: rawURL,
            chunkOffset: chunkOffset,
            chunkDuration: chunkDuration,
            logPrefix: logPrefix
        ) ?? []
    }

    private func transcribeMicChunk(
        at url: URL,
        chunkOffset: TimeInterval,
        chunkDuration: TimeInterval,
        logPrefix: String
    ) async -> [SpeechSegment]? {
        fputs("\(logPrefix) (offset=\(String(format: "%.0f", chunkOffset))s, source=raw)\n", stderr)
        do {
            let result = try await transcriptionCoordinator.transcribeMeetingChunk(
                at: url,
                backend: currentBackend(),
                cohereLanguage: config.resolvedCohereLanguage,
                bodhanLanguage: config.resolvedBodhanLanguage,
                bodhanOutputMode: config.resolvedBodhanOutputMode,
                whisperLanguage: config.resolvedWhisperLanguage,
                parakeetLanguage: config.resolvedParakeetLanguage,
                appleSpeechLanguage: config.resolvedAppleSpeechLanguage
            )
            if !result.text.isEmpty {
                fputs("[meeting] mic chunk transcribed (raw): \"\(result.text.count) characters...\"\n", stderr)
                let normalizedSegments = MicTurnNormalizer.normalize(
                    result: result,
                    startTime: chunkOffset,
                    endTime: chunkOffset + max(chunkDuration, 0.1)
                )
                if normalizedSegments.isEmpty {
                    micChunkHealthTracker.noteEmptyChunk()
                } else {
                    micChunkHealthTracker.noteSuccessfulChunk()
                }
                return normalizedSegments
            }
            micChunkHealthTracker.noteEmptyChunk()
            return []
        } catch {
            micChunkHealthTracker.noteFailedChunk()
            fputs("[meeting] mic chunk transcription failed (raw): \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            return nil
        }
    }

    private func cleanupTemporaryChunkURLs(_ urls: URL?...) {
        urls.compactMap { $0 }.forEach { url in
            try? FileManager.default.removeItem(at: url)
        }
    }

    private func normalizeSystemTranscription(
        result: SpeechTranscriptionResult,
        startTime: TimeInterval,
        endTime: TimeInterval
    ) -> [SpeechSegment] {
        SystemTurnNormalizer.normalize(
            result: result,
            startTime: startTime,
            endTime: endTime
        )
    }

    /// The length of the recording without its pauses. Every line stands on that same clock.
    private func recordedSeconds(until end: Date, startedAt start: Date) -> TimeInterval {
        recordedTime?.seconds(at: end) ?? max(end.timeIntervalSince(start), 0)
    }

    /// What the speech pass over the whole file found, with the sample count the file gave instead of
    /// the samples. Holding the count lets the repair pass release the recording before any
    /// transcription starts.
    private struct SystemSpeechAssessment {
        let fileSegments: [VadSegment]
        let speechSegments: [VadSegment]
        let health: MeetingTranscriptHealthSnapshot
        let fileSampleCount: Int
    }

    /// Reads the system file for the speech detector and evaluates the transcript health.
    /// The walk reads the file in windows and carries the detector state from chunk to chunk,
    /// so a long recording never lies in memory whole. Only the per-chunk probabilities are
    /// kept and segmented once at the end with the same config as the whole-file read, which
    /// gives the same segments because the chunks and the state chain are the same. A file the
    /// walk cannot read is answered by the whole-file read.
    private func assessSystemSpeech(
        vadManager: VadManager,
        systemAudioURL: URL,
        existingSystemSegments: [SpeechSegment]
    ) async throws -> SystemSpeechAssessment {
        let config = VadSegmentationConfig(maxSpeechDuration: 10.0, speechPadding: 0.15)
        let initialState = await vadManager.makeStreamState()
        let fileRead = try await SystemRepairRangeReader.walk(
            file: systemAudioURL,
            initialState: initialState
        ) { chunk, state in
            let result = try await vadManager.processStreamingChunk(chunk, state: state, config: config)
            return (probability: result.probability, state: result.state)
        }
        let fileSegments: [VadSegment]
        let fileSampleCount: Int
        switch fileRead {
        case .streamed(let probabilities, let streamedSampleCount):
            // segmentSpeech(from:) reads only the probability of each result. The other fields
            // are rebuilt as the whole-file read would have set them, with one shared empty
            // state in place of the recurrent state the walk released.
            let threshold = await vadManager.currentConfig.defaultThreshold
            let emptyState = VadState.initial()
            let results = probabilities.map { probability in
                VadResult(
                    probability: probability,
                    isVoiceActive: probability >= threshold,
                    processingTime: 0,
                    outputState: emptyState
                )
            }
            fileSegments = await vadManager.segmentSpeech(
                from: results,
                totalSamples: streamedSampleCount,
                config: config
            )
            fileSampleCount = streamedSampleCount
        case .wholeFile(let samples):
            // A file the walk cannot read, in another format for example.
            fileSegments = try await vadManager.segmentSpeech(samples, config: config)
            fileSampleCount = samples.count
        }
        // Positions in the file only cut audio. Everything compared or kept is on the meeting clock.
        let speechSegments = Self.speechOnMeetingClock(fileSegments, trace: captureTrace.withLock { $0 })
        let health = MeetingTranscriptHealthMonitor.evaluate(
            existingSegments: existingSystemSegments,
            offlineSpeechSegments: speechSegments,
            chunkHealth: systemChunkHealthTracker.snapshot()
        )
        return SystemSpeechAssessment(
            fileSegments: fileSegments,
            speechSegments: speechSegments,
            health: health,
            fileSampleCount: fileSampleCount
        )
    }

    /// The samples of one repair segment. The range read opens only that range of the file. When
    /// the file cannot give the range, the whole-file read of today answers instead, so a failure
    /// never changes the text a segment transcribes to.
    static func repairSegmentSamples(
        from url: URL,
        startSample: Int,
        endSample: Int,
        fileSampleCount: Int
    ) throws -> [Float] {
        do {
            return try SystemRepairRangeReader.read(
                from: url,
                startSample: startSample,
                endSample: endSample,
                fileSampleCount: fileSampleCount
            )
        } catch {
            let samples = try AudioConverter().resampleAudioFile(url)
            guard startSample >= 0, endSample > startSample, endSample <= samples.count else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return Array(samples[startSample..<endSample])
        }
    }

    private func repairSystemSegmentsIfNeeded(
        existingSystemSegments: [SpeechSegment],
        systemAudioURL: URL,
        meetingStart: Date,
        endTime: Date
    ) async -> MeetingTranscriptRecoveryResult {
        let totalDuration = recordedSeconds(until: endTime, startedAt: meetingStart)

        guard let vadManager = await transcriptionCoordinator.getVadManager() else {
            if existingSystemSegments.isEmpty {
                return .replace(await fallbackToFullSessionSystemTranscription(
                    systemAudioURL: systemAudioURL,
                    meetingDuration: totalDuration
                ))
            }
            return .none
        }

        do {
            let assessment = try await assessSystemSpeech(
                vadManager: vadManager,
                systemAudioURL: systemAudioURL,
                existingSystemSegments: existingSystemSegments
            )
            fputs("[meeting] system \(assessment.health.summaryLine.dropFirst("[meeting] ".count))\n", stderr)

            switch assessment.health.action {
            case .accept:
                return .none
            case .fullFallback(let reason):
                fputs("[meeting] transcript health triggered full system fallback: \(reason)\n", stderr)
                let lines = await fallbackToFullSessionSystemTranscription(
                    systemAudioURL: systemAudioURL,
                    meetingDuration: totalDuration
                )
                let fileEnd = Self.meetingClock(Double(assessment.fileSampleCount) / Double(VadManager.sampleRate),
                                                trace: captureTrace.withLock { $0 })
                guard let replacement = Self.replacement(for: existingSystemSegments, with: lines, fileEnd: fileEnd) else {
                    return .none
                }
                return .replace(replacement)
            case .selectiveRepair(let repairSegments):
                guard !repairSegments.isEmpty else { return .none }

                fputs("[meeting] repairing \(repairSegments.count) uncovered system speech regions\n", stderr)

                var repairedSegments: [SpeechSegment] = []
                for (fileSegment, speechSegment) in zip(assessment.fileSegments, assessment.speechSegments)
                where repairSegments.contains(where: { $0.startTime == speechSegment.startTime }) {
                    let startSample = max(0, fileSegment.startSample(sampleRate: VadManager.sampleRate))
                    let endSample = min(assessment.fileSampleCount, fileSegment.endSample(sampleRate: VadManager.sampleRate))
                    guard endSample > startSample else { continue }

                    let segmentURL = try WavWriter.writeTemporaryWAV(
                        samples: Self.repairSegmentSamples(
                            from: systemAudioURL,
                            startSample: startSample,
                            endSample: endSample,
                            fileSampleCount: assessment.fileSampleCount
                        ),
                        directoryName: Self.micRepairDirectoryName
                    )
                    defer { try? FileManager.default.removeItem(at: segmentURL) }

                    let result = try await transcriptionCoordinator.transcribeMeeting(
                        at: segmentURL,
                        backend: currentBackend(),
                        cohereLanguage: config.resolvedCohereLanguage,
                        bodhanLanguage: config.resolvedBodhanLanguage,
                        bodhanOutputMode: config.resolvedBodhanOutputMode,
                        whisperLanguage: config.resolvedWhisperLanguage,
                        parakeetLanguage: config.resolvedParakeetLanguage,
                        appleSpeechLanguage: config.resolvedAppleSpeechLanguage
                    )
                    repairedSegments.append(contentsOf: normalizeSystemTranscription(
                        result: result,
                        startTime: speechSegment.startTime,
                        endTime: speechSegment.endTime
                    ))
                }
                return repairedSegments.isEmpty ? .none : .append(repairedSegments)
            }
        } catch {
            fputs("[meeting] system repair pass failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            if existingSystemSegments.isEmpty {
                return .replace(await fallbackToFullSessionSystemTranscription(
                    systemAudioURL: systemAudioURL,
                    meetingDuration: totalDuration
                ))
            }
            return .none
        }
    }

    private func fallbackToFullSessionSystemTranscription(
        systemAudioURL: URL,
        meetingDuration: Double
    ) async -> [SpeechSegment] {
        fputs("[meeting] no system chunks survived, falling back to full-session system transcription\n", stderr)
        do {
            let result = try await transcriptionCoordinator.transcribeMeeting(
                at: systemAudioURL,
                backend: currentBackend(),
                cohereLanguage: config.resolvedCohereLanguage,
                bodhanLanguage: config.resolvedBodhanLanguage,
                bodhanOutputMode: config.resolvedBodhanOutputMode,
                whisperLanguage: config.resolvedWhisperLanguage,
                parakeetLanguage: config.resolvedParakeetLanguage,
                appleSpeechLanguage: config.resolvedAppleSpeechLanguage
            )
            return Self.linesOnMeetingClock(normalizeSystemTranscription(
                result: result,
                startTime: 0,
                endTime: meetingDuration
            ), trace: captureTrace.withLock { $0 })
        } catch {
            fputs("[meeting] full-session system fallback transcription failed: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            return []
        }
    }
}
