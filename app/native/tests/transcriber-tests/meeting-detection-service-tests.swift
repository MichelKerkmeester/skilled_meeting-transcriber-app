// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Detection Service Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CoreAudio
import Foundation
import os
import Testing
@testable import TranscriberApp

/// Drives the detection service through its real evaluation path with the
/// attribution service and the end signal reader replaced by host models, so
/// the policy decisions and the lifecycle ordering run the way the monitor
/// wires them in the app.
@Suite("MeetingDetectionService", .serialized)
@MainActor
struct MeetingDetectionServiceTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Holds the first reader reset that arrives after it is armed, and lets
    /// every other reset through, so a test can land another lifecycle change
    /// inside that one suspension.
    private actor ResetGate {
        private var armed = false
        private var held: CheckedContinuation<Void, Never>?
        private var arrival: CheckedContinuation<Void, Never>?

        func arm() { armed = true }

        func pass() async {
            guard armed else { return }
            armed = false
            await withCheckedContinuation { continuation in
                held = continuation
                arrival?.resume()
                arrival = nil
            }
        }

        func waitUntilHeld() async {
            guard held == nil else { return }
            await withCheckedContinuation { arrival = $0 }
        }

        func open() {
            held?.resume()
            held = nil
        }
    }

    /// One call client behind one CoreAudio object. A device switch recreates
    /// the object while the process keeps running, which is the transient miss
    /// the tracked refresh and the re-acquisition exist for.
    private final class CallHost: @unchecked Sendable {
        private let lock = NSLock()
        private var storedObjectID: AudioObjectID?
        private var storedInputRunning = true
        private var storedProcessAlive = true
        private var storedFullCollects = 0
        private var storedTrackedCollects = 0
        private var storedReaderReads = 0

        let pid: pid_t = 4242
        let bundleID = "com.tinyspeck.slackmacgap"
        let startTime: TimeInterval = 1_800_000_000

        init(objectID: AudioObjectID?) {
            storedObjectID = objectID
        }

        var objectID: AudioObjectID? {
            get { lock.lock(); defer { lock.unlock() }; return storedObjectID }
            set { lock.lock(); storedObjectID = newValue; lock.unlock() }
        }

        var inputRunning: Bool {
            get { lock.lock(); defer { lock.unlock() }; return storedInputRunning }
            set { lock.lock(); storedInputRunning = newValue; lock.unlock() }
        }

        var processAlive: Bool {
            get { lock.lock(); defer { lock.unlock() }; return storedProcessAlive }
            set { lock.lock(); storedProcessAlive = newValue; lock.unlock() }
        }

        var fullCollects: Int {
            lock.lock(); defer { lock.unlock() }; return storedFullCollects
        }

        var trackedCollects: Int {
            lock.lock(); defer { lock.unlock() }; return storedTrackedCollects
        }

        var readerReads: Int {
            lock.lock(); defer { lock.unlock() }; return storedReaderReads
        }

        func client(objectID: AudioObjectID, input: Bool) -> AudioProcessActivity {
            AudioProcessActivity(
                audioObjectID: objectID,
                pid: pid,
                bundleID: bundleID,
                appName: "Slack",
                isRunningInput: input,
                isRunningOutput: true,
                deviceIDs: [],
                processStartTime: startTime
            )
        }

        /// The collector semantics: a full enumeration lists only input-running
        /// processes, a tracked refresh re-reads each retained object, and an
        /// object that is gone drops out of the refresh. The end
        /// reader re-reads the same objects itself, so its reads stay out of
        /// the count that proves the service refresh ran.
        func collect(tracked: [AudioProcessActivity]?, byReader: Bool = false) -> [AudioProcessActivity] {
            lock.lock()
            if tracked == nil {
                storedFullCollects += 1
            } else if byReader {
                storedReaderReads += 1
            } else {
                storedTrackedCollects += 1
            }
            let objectID = storedObjectID
            let inputRunning = storedInputRunning
            let processAlive = storedProcessAlive
            lock.unlock()
            guard processAlive, let objectID else { return [] }
            guard let tracked else {
                return inputRunning ? [client(objectID: objectID, input: true)] : []
            }
            return tracked.compactMap { process in
                guard process.audioObjectID == objectID else { return nil }
                return client(objectID: objectID, input: inputRunning)
            }
        }

        func reacquire(pids: Set<pid_t>) -> [AudioProcessActivity] {
            guard pids.contains(pid), processAlive, let objectID else { return [] }
            return [client(objectID: objectID, input: inputRunning)]
        }
    }

    private func makeContext(
        monitoringMode: MeetingMonitoringMode = .discovery,
        isRecording: Bool = false,
        callEndGraceSeconds: TimeInterval = 3,
        deviceMicActive: Bool = true,
        callEndSilenceThresholdSeconds: TimeInterval = 600
    ) -> MeetingDetectionEvaluationContext {
        MeetingDetectionEvaluationContext(
            deviceMicActive: deviceMicActive,
            cameraActive: false,
            sensorAttributions: .empty,
            calendarEvent: nil,
            detectionEnabled: true,
            isRecording: isRecording,
            isStartingRecording: false,
            selfAudioActivityActive: false,
            monitoringMode: monitoringMode,
            isCalendarNotificationVisible: false,
            promptVisibility: MeetingPromptVisibility(isVisible: false, currentPromptID: nil, shownAt: nil),
            mutedBundleIDs: [],
            runningApps: [],
            foregroundBundleID: nil,
            callEndGraceSeconds: callEndGraceSeconds,
            callEndClassOverride: "",
            isPausedRecording: false,
            callEndCountdownSeconds: 10,
            callEndSilenceThresholdSeconds: callEndSilenceThresholdSeconds,
            callEndMergeFloorSeconds: 10,
            callEndSplitThresholdSeconds: 60
        )
    }

    private func makeSource() -> MeetingAutoStopSource {
        MeetingAutoStopSource(candidate: MeetingCandidate(
            id: "slack",
            platform: .unknown,
            appName: "Slack",
            url: nil,
            evidence: [.audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: "com.tinyspeck.slackmacgap"
        ))
    }

    /// The deadline only bounds a failing run. In a loaded gate each hop to the
    /// main actor can queue for many seconds, so a short one would fail a
    /// service that is merely waiting its turn.
    private func waitUntil(timeout: TimeInterval = 180, condition: () async -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if await condition() { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return await condition()
    }

    private func makeService(host: CallHost, gate: ResetGate) -> (MeetingDetectionService, AudioAttributionService) {
        let audioService = AudioAttributionService(collect: { tracked in host.collect(tracked: tracked) })
        let context = makeContext()
        let service = MeetingDetectionService(
            contextProvider: { _ in context },
            activityHandler: { _ in },
            promptHandler: { _ in },
            endDecisionHandler: { _, _, _ in },
            nextCallHandler: { _, _ in },
            audioAttributionService: audioService,
            endSignalReader: MeetingEndSignalReader(afterReset: { await gate.pass() })
        )
        return (service, audioService)
    }

    @Test("a start that lands during a stop cleanup waits for the cleanup before its own session")
    func startWaitsForStopCleanup() async {
        let gate = ResetGate()
        let host = CallHost(objectID: 77)
        let (service, audioService) = makeService(host: host, gate: gate)

        // The first session evaluates nothing, and one direct scan seeds the
        // tracked list. A discovery session may retry its scan on the wall clock,
        // which would move the scan count below in a loaded gate.
        await service.start(generation: 1, monitoringMode: .suspended(sessionID: nil))
        _ = await audioService.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await audioService.waitForObservation()
        #expect(await audioService.trackedProcessesSnapshot().count == 1)
        #expect(host.fullCollects == 1)

        // The stop is held inside its cleanup, before the attribution reset.
        await gate.arm()
        let stopTask = Task { await service.stop(generation: 2) }
        await gate.waitUntilHeld()

        // A start that lands now must wait for the cleanup instead of beginning
        // its session against state the stop is still clearing.
        let startTask = Task { await service.start(generation: 3, monitoringMode: .discovery) }
        try? await Task.sleep(for: .milliseconds(300))
        #expect(host.fullCollects == 1)

        // The start then runs its own scan against the cleared state, and the
        // result stays instead of being wiped by a late reset. The new session
        // may add its retry scan before the check runs.
        await gate.open()
        await stopTask.value
        await startTask.value
        let published = await waitUntil {
            guard host.fullCollects >= 2 else { return false }
            return await audioService.trackedProcessesSnapshot().count == 1
        }
        #expect(published)
        await service.stop(generation: 4)
    }

    @Test("a mode change that resumes after a newer mode change or a stop installs no loop")
    func overtakenModeChangeInstallsNothing() async {
        let liveness = MeetingMonitoringMode.sourceLiveness(sessionID: 1, source: makeSource())
        for endsWithStop in [false, true] {
            let gate = ResetGate()
            let (service, _) = makeService(host: CallHost(objectID: nil), gate: gate)
            await service.start(generation: 1, monitoringMode: .suspended(sessionID: nil))
            #expect(await service.currentFallbackInterval == nil)

            await gate.arm()
            let overtaken = Task { await service.suppressWhileActive(monitoringMode: liveness) }
            await gate.waitUntilHeld()
            if endsWithStop {
                await service.stop(generation: 2)
            } else {
                await service.suppressWhileActive(monitoringMode: .suspended(sessionID: 1))
            }
            await gate.open()
            await overtaken.value
            #expect(await service.currentFallbackInterval == nil)
            await service.stop(generation: 3)
        }
    }

    @Test("a mode change that lands inside a start keeps its own loop state")
    func startInstallsTheModeThatIsCurrentWhenItResumes() async {
        let gate = ResetGate()
        let (service, _) = makeService(host: CallHost(objectID: nil), gate: gate)
        await gate.arm()
        let startTask = Task { await service.start(generation: 1, monitoringMode: .discovery) }
        await gate.waitUntilHeld()
        await service.suppressWhileActive(monitoringMode: .suspended(sessionID: 1))
        await gate.open()
        await startTask.value
        #expect(await service.currentFallbackInterval == nil)
        await service.stop(generation: 2)
    }

    @Test("a tracked refresh still runs through evaluation while a recording suppresses the prompt")
    func trackedRefreshRunsWhileSuppressed() async {
        let host = CallHost(objectID: 77)
        let audioService = AudioAttributionService(
            collect: { tracked in host.collect(tracked: tracked) },
            reacquireClients: { pids in host.reacquire(pids: pids) },
            processLiveness: { _ in host.processAlive }
        )
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in host.collect(tracked: processes, byReader: true) },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in host.processAlive }
        )
        let source = makeSource()
        let livenessMode = MeetingMonitoringMode.sourceLiveness(sessionID: 1, source: source)
        var context = makeContext()
        var recordedDecision: MeetingCallEndDecision?
        let service = MeetingDetectionService(
            contextProvider: { _ in context },
            activityHandler: { _ in },
            promptHandler: { _ in },
            endDecisionHandler: { decision, _, _ in recordedDecision = decision },
            nextCallHandler: { _, _ in },
            audioAttributionService: audioService,
            endSignalReader: reader
        )

        // Discovery seeds the tracked list with the running client, the way the
        // monitor seeds it before a recording starts.
        await service.start(generation: 1, monitoringMode: .discovery)
        let seeded = await waitUntil {
            await audioService.trackedProcessesSnapshot().count == 1
        }
        #expect(seeded)

        // The recording starts: the mode turns to source liveness and the prompt
        // is suppressed for the whole recording.
        let trackedBefore = host.trackedCollects
        context = makeContext(monitoringMode: livenessMode, isRecording: true, callEndGraceSeconds: 0.2)
        await service.suppressWhileActive(monitoringMode: livenessMode)
        await service.scheduleEvaluation(.fallbackTimer, monitoringMode: livenessMode)

        // The tracked refresh still runs through the evaluation and the policy
        // while the prompt is suppressed, because the call-end read needs it.
        // The end reader must also have seen the running input, because only an
        // input it saw running can read as released later.
        let refreshed = await waitUntil {
            host.trackedCollects > trackedBefore && host.readerReads >= 1
        }
        #expect(refreshed)

        // A device switch recreates the CoreAudio object while the process keeps
        // running. The tracked refresh marks the entry stale and the re-acquire
        // brings the recreated object back into the tracked list.
        host.objectID = 78
        await service.scheduleEvaluation(.manualRefresh, monitoringMode: livenessMode)
        let reacquired = await waitUntil {
            await audioService.trackedProcessesSnapshot().first?.audioObjectID == 78
        }
        #expect(reacquired)

        // The call ends while the app stays open: the input flag flips on the
        // tracked object and the release reaches the policy past the grace.
        host.inputRunning = false
        await service.scheduleEvaluation(.manualRefresh, monitoringMode: livenessMode)
        try? await Task.sleep(for: .milliseconds(350))
        await service.scheduleEvaluation(.manualRefresh, monitoringMode: livenessMode)
        let ended = await waitUntil { recordedDecision != nil }
        #expect(ended)
        #expect(recordedDecision?.reason?.signal == .inputRelease)
        await service.stop(generation: 2)
    }

    @Test("a recording that starts before discovery tracked a client seeds the tracked list once")
    func sourceLivenessSeedsEmptyTrackedList() async {
        let host = CallHost(objectID: 77)
        let audioService = AudioAttributionService(
            collect: { tracked in host.collect(tracked: tracked) },
            reacquireClients: { pids in host.reacquire(pids: pids) },
            processLiveness: { _ in host.processAlive }
        )
        let context = makeContext()
        let service = MeetingDetectionService(
            contextProvider: { _ in context },
            activityHandler: { _ in },
            promptHandler: { _ in },
            endDecisionHandler: { _, _, _ in },
            nextCallHandler: { _, _ in },
            audioAttributionService: audioService
        )
        let source = makeSource()
        await service.start(generation: 1, monitoringMode: .suspended(sessionID: nil))
        #expect(host.fullCollects == 0)
        await service.suppressWhileActive(
            monitoringMode: .sourceLiveness(sessionID: 1, source: source)
        )
        let seeded = await waitUntil {
            guard host.fullCollects == 1 else { return false }
            return await audioService.trackedProcessesSnapshot().count == 1
        }
        #expect(seeded)
        await service.stop(generation: 2)
    }

    @Test("two polls on the same end evidence report once and alive re-arms the report")
    func sameEndEvidenceReportsOnceUntilAlive() async {
        let host = CallHost(objectID: 77)
        let audioService = AudioAttributionService(
            collect: { tracked in host.collect(tracked: tracked) },
            reacquireClients: { pids in host.reacquire(pids: pids) },
            processLiveness: { _ in host.processAlive }
        )
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in host.collect(tracked: processes, byReader: true) },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in host.processAlive }
        )
        let source = makeSource()
        let livenessMode = MeetingMonitoringMode.sourceLiveness(sessionID: 1, source: source)
        var context = makeContext()
        var decisions: [MeetingCallEndDecision] = []
        var aliveCalls = 0
        let service = MeetingDetectionService(
            contextProvider: { _ in context },
            activityHandler: { _ in },
            promptHandler: { _ in },
            endDecisionHandler: { decision, _, _ in decisions.append(decision) },
            nextCallHandler: { _, _ in },
            audioAttributionService: audioService,
            endSignalReader: reader,
            callEndAliveHandler: { aliveCalls += 1 }
        )
        _ = await audioService.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await audioService.waitForObservation()
        await service.start(generation: 1, monitoringMode: .suspended(sessionID: nil))
        context = makeContext(monitoringMode: livenessMode, isRecording: true, callEndGraceSeconds: 0.05)

        await service.testingEvaluateNow()
        host.inputRunning = false
        await service.testingEvaluateNow()
        try? await Task.sleep(for: .milliseconds(80))
        await service.testingEvaluateNow()
        await service.testingEvaluateNow()
        #expect(decisions.count == 1)
        #expect(decisions.first?.reason?.signal == .inputRelease)
        #expect(aliveCalls == 0)

        await service.resetCallEndReportState()
        await service.testingEvaluateNow()
        #expect(decisions.count == 2)

        host.inputRunning = true
        await service.testingEvaluateNow()
        #expect(aliveCalls == 1)
        await service.stop(generation: 2)
    }

    @Test("an untracked browser with an unreadable room reports a likely end once")
    func untrackedBrowserUnreadableRoomReportsLikelyEnd() async {
        final class BrowserState {
            var assertionHeld = true
            var roomPresent: Bool? = true
        }
        let state = BrowserState()
        let source = MeetingAutoStopSource(candidate: MeetingCandidate(
            id: "meet-browser",
            platform: .googleMeet,
            appName: "Chrome",
            url: "meet.google.com/aaa-bbbb-ccc",
            evidence: [.browserURL, .audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: "com.google.Chrome"
        ))
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { $0 },
            readAssertion: { _ in state.assertionHeld },
            readRoomPresence: { _ in state.roomPresent },
            processLiveness: { _ in false }
        )
        let audioService = AudioAttributionService(collect: { _ in [] })
        let livenessMode = MeetingMonitoringMode.sourceLiveness(sessionID: 1, source: source)
        var context = makeContext()
        var decisions: [MeetingCallEndDecision] = []
        let service = MeetingDetectionService(
            contextProvider: { _ in context },
            activityHandler: { _ in },
            promptHandler: { _ in },
            endDecisionHandler: { decision, _, _ in decisions.append(decision) },
            nextCallHandler: { _, _ in },
            audioAttributionService: audioService,
            endSignalReader: reader
        )
        await service.start(generation: 1, monitoringMode: .suspended(sessionID: nil))
        context = makeContext(monitoringMode: livenessMode, isRecording: true, callEndGraceSeconds: 0.05)
        await service.testingEvaluateNow()
        state.assertionHeld = false
        state.roomPresent = nil
        await service.testingEvaluateNow()
        try? await Task.sleep(for: .milliseconds(80))
        await service.testingEvaluateNow()
        await service.testingEvaluateNow()
        #expect(decisions.count == 1)
        guard case .likely(let reason) = decisions.first else {
            Issue.record("expected a likely end notice")
            return
        }
        #expect(reason.signal == .assertionClear)
        #expect(MeetingCallEndPolicy.action(
            decision: decisions.first ?? .unknown,
            rule: MeetingCallEndPolicy.rule(for: source, trackedClientAvailable: false),
            autoStopEnabled: true
        ) == .warnOnly)
        await service.stop(generation: 2)
    }

    @Test("after Keep recording a fresh silence run reports once again through the service")
    func keepRecordingFreshSilenceRunReportsAgain() async {
        final class QuietState { var quiet = true }
        let state = QuietState()
        let source = MeetingAutoStopSource(candidate: MeetingCandidate(
            id: "meet-browser",
            platform: .googleMeet,
            appName: "Chrome",
            url: "meet.google.com/aaa-bbbb-ccc",
            evidence: [.browserURL, .audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: "com.google.Chrome"
        ))
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { $0 },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in false }
        )
        let audioService = AudioAttributionService(collect: { _ in [] })
        let livenessMode = MeetingMonitoringMode.sourceLiveness(sessionID: 1, source: source)
        var context = makeContext()
        var decisions: [MeetingCallEndDecision] = []
        let service = MeetingDetectionService(
            contextProvider: { _ in context },
            activityHandler: { _ in },
            promptHandler: { _ in },
            endDecisionHandler: { decision, _, _ in decisions.append(decision) },
            nextCallHandler: { _, _ in },
            audioAttributionService: audioService,
            endSignalReader: reader
        )
        let clock = OSAllocatedUnfairLock(initialState: now)
        await service.setClock { clock.withLock { $0 } }
        await service.start(generation: 1, monitoringMode: .suspended(sessionID: nil))
        context = makeContext(
            monitoringMode: livenessMode,
            isRecording: true,
            deviceMicActive: !state.quiet,
            callEndSilenceThresholdSeconds: MeetingSilenceAutoStopTracker.thresholdRange.lowerBound
        )
        // The tracker clamps its threshold to minutes, so the test moves its clock past it.
        await service.testingEvaluateNow()
        clock.withLock { $0 += 2 * MeetingSilenceAutoStopTracker.thresholdRange.lowerBound }
        await service.testingEvaluateNow()
        #expect(decisions.count == 1)
        #expect(decisions.first?.reason?.signal == .silence)

        await service.keepRecordingAfterCallEnd(countdownSeconds: 1)
        await service.testingEvaluateNow()
        clock.withLock { $0 += 2 * MeetingSilenceAutoStopTracker.thresholdRange.lowerBound }
        await service.testingEvaluateNow()
        #expect(decisions.count == 2)
        #expect(decisions.last?.reason?.signal == .silence)
        await service.stop(generation: 2)
    }
}
