// ───────────────────────────────────────────────────────────────
// MODULE: Meeting End Signal Reader Integration Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CoreAudio
import Darwin
import Foundation
import Testing
@testable import TranscriberApp

/// Drives the reader through the real attribution service, the way the
/// monitor wires them during source liveness, so a quit is proven to reach
/// the end policy after the service prunes the vanished client out of its
/// tracked list.
@Suite("MeetingEndSignalReaderIntegration")
struct MeetingEndSignalReaderIntegrationTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let grace: TimeInterval = 3
    /// The service bounds a recovery on the wall clock. A loaded gate can hold
    /// one hop longer than the default window, so a test that walks several
    /// polls opens it. The expiry has its own test with a short window.
    private let wideRecoveryWindow: TimeInterval = 86_400

    private func makeSource(bundle: String) -> MeetingAutoStopSource {
        MeetingCandidate(
            id: bundle,
            platform: .unknown,
            appName: bundle,
            url: nil,
            evidence: [.audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: bundle
        ).asAutoStopSource()
    }

    /// A pid that is really gone: a short-lived process this test reaps, so
    /// the default liveness probe proves it dead exactly as in production.
    private func reapedPID() throws -> pid_t {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sleep")
        process.arguments = ["30"]
        try process.run()
        let pid = process.processIdentifier
        process.terminate()
        process.waitUntilExit()
        return pid
    }

    @Test("a quit client past the grace stops the recording through the running attribution service")
    func quitClientReachesPolicyThroughService() async throws {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        let clientPID = try reapedPID()
        final class HAL { var clientPresent = true }
        let hal = HAL()
        let client = AudioProcessActivity(
            audioObjectID: 77,
            pid: clientPID,
            bundleID: "com.tinyspeck.slackmacgap",
            appName: "Slack",
            isRunningInput: true,
            isRunningOutput: true,
            deviceIDs: []
        )
        let service = AudioAttributionService(collect: { tracked in
            guard let tracked else { return hal.clientPresent ? [client] : [] }
            return hal.clientPresent ? tracked : []
        })
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in hal.clientPresent ? processes : [] },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil }
        )

        // Discovery seeds the tracked list with the running client.
        _ = await service.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        var snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.count == 1)

        let running = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: now
        )
        #expect(running.input == .running)

        // The client quits. The reader still holds the stale snapshot.
        hal.clientPresent = false
        let quitAt = now.addingTimeInterval(2)
        let quit = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: quitAt
        )
        #expect(quit.input == .released)
        #expect(quit.inputReleasedSince == quitAt)

        // The service's tracked refresh prunes the vanished client.
        _ = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.isEmpty)

        // The next poll arrives with the pruned list and must keep the release.
        let pruned = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty,
            now: quitAt.addingTimeInterval(1)
        )
        #expect(pruned.input == .released)
        #expect(pruned.trackedClientAvailable)
        #expect(pruned.inputReleasedSince == quitAt)

        // Past the grace the policy stops the recording.
        let laterAt = quitAt.addingTimeInterval(4)
        let later = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: laterAt
        )
        let rule = MeetingCallEndPolicy.rule(
            for: source, trackedClientAvailable: later.trackedClientAvailable
        )
        let decision = MeetingCallEndPolicy.decide(
            signals: later, rule: rule, grace: grace, now: laterAt
        )
        #expect(decision.reason?.signal == .inputRelease)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .stopNow)
    }

    @Test("a vanished client whose process still runs reads unknown, not released")
    func transientObjectLossWithLiveProcessStaysUnknown() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class HAL { var objectPresent = true }
        let hal = HAL()
        let client = AudioProcessActivity(
            audioObjectID: 77,
            pid: getpid(),
            bundleID: "com.tinyspeck.slackmacgap",
            appName: "Slack",
            isRunningInput: true,
            isRunningOutput: true,
            deviceIDs: []
        )
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in hal.objectPresent ? processes : [] },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil }
        )
        let running = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        #expect(running.input == .running)

        // The CoreAudio object vanishes while the process keeps running, the
        // transient miss a device switch or a failed property read causes.
        hal.objectPresent = false
        let dropped = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty,
            now: now.addingTimeInterval(1)
        )
        #expect(dropped.input == .unknown)
        #expect(dropped.inputReleasedSince == nil)
        #expect(!dropped.trackedClientAvailable)

        let pruned = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty,
            now: now.addingTimeInterval(2)
        )
        #expect(pruned.input == .unknown)
        #expect(pruned.inputReleasedSince == nil)
    }

    @Test("a transient miss followed by a service prune still ends the call when the app stays open")
    func transientMissThenPruneThenRealEndFires() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class HAL {
            var currentObjectID: AudioObjectID? = 77
            var inputRunning = true
            var processAlive = true
        }
        let hal = HAL()
        let pid = getpid()
        func client(objectID: AudioObjectID, input: Bool) -> AudioProcessActivity {
            AudioProcessActivity(
                audioObjectID: objectID,
                pid: pid,
                bundleID: "com.tinyspeck.slackmacgap",
                appName: "Slack",
                isRunningInput: input,
                isRunningOutput: true,
                deviceIDs: [],
                processStartTime: 1_800_000_000
            )
        }
        // The collect closure models the collector semantics: a tracked
        // refresh resolves each retained object and reads its current flags,
        // and a full enumeration lists only input-running processes.
        let service = AudioAttributionService(
            collect: { tracked in
                guard let tracked else {
                    guard hal.processAlive, hal.inputRunning, let objectID = hal.currentObjectID else {
                        return []
                    }
                    return [client(objectID: objectID, input: true)]
                }
                return tracked.compactMap { process in
                    guard process.audioObjectID == hal.currentObjectID else { return nil }
                    return client(objectID: process.audioObjectID!, input: hal.inputRunning)
                }
            },
            reacquireClients: { pids in
                guard pids.contains(pid), hal.processAlive, let objectID = hal.currentObjectID else {
                    return []
                }
                return [client(objectID: objectID, input: hal.inputRunning)]
            },
            processLiveness: { _ in hal.processAlive }
        )
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in
                processes.compactMap { process in
                    guard process.audioObjectID == hal.currentObjectID else { return nil }
                    return client(objectID: process.audioObjectID!, input: hal.inputRunning)
                }
            },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in hal.processAlive }
        )

        // Discovery seeds the tracked list with the running client.
        _ = await service.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        var snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.count == 1)
        let running = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: now
        )
        #expect(running.input == .running)

        // A device switch recreates the CoreAudio object, so the tracked
        // refresh loses the client while the process keeps running.
        hal.currentObjectID = 78
        _ = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        // The service re-acquires the recreated object by pid instead of
        // leaving tracking empty for the rest of the call.
        #expect(snapshot.count == 1)
        #expect(snapshot.first?.audioObjectID == 78)
        let recovered = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty,
            now: now.addingTimeInterval(1)
        )
        #expect(recovered.input == .running)

        // The huddle ends while Slack stays open: the input flag flips on the
        // tracked object and the release reaches the policy.
        hal.inputRunning = false
        _ = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        let releasedAt = now.addingTimeInterval(2)
        let released = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: releasedAt
        )
        #expect(released.input == .released)
        #expect(released.inputReleasedSince == releasedAt)

        let laterAt = releasedAt.addingTimeInterval(4)
        let later = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: laterAt
        )
        let rule = MeetingCallEndPolicy.rule(
            for: source, trackedClientAvailable: later.trackedClientAvailable
        )
        let decision = MeetingCallEndPolicy.decide(
            signals: later, rule: rule, grace: grace, now: laterAt
        )
        #expect(decision.reason?.signal == .inputRelease)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .stopNow)
    }

    @Test("a call end with the mic evidence gone still re-acquires the client and fires the end")
    func callEndWithoutMicEvidenceStillReacquires() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class HAL {
            var currentObjectID: AudioObjectID? = 77
            var inputRunning = true
            var objectReadable = true
            var processAlive = true
        }
        let hal = HAL()
        let pid = getpid()
        func client(input: Bool) -> AudioProcessActivity {
            AudioProcessActivity(
                audioObjectID: hal.currentObjectID,
                pid: pid,
                bundleID: "com.tinyspeck.slackmacgap",
                appName: "Slack",
                isRunningInput: input,
                isRunningOutput: true,
                deviceIDs: [],
                processStartTime: 1_800_000_000
            )
        }
        var reacquireAttempts = 0
        let service = AudioAttributionService(
            collect: { tracked in
                guard let tracked else {
                    guard hal.processAlive, hal.objectReadable, hal.currentObjectID != nil else { return [] }
                    return [client(input: hal.inputRunning)]
                }
                return tracked.compactMap { process in
                    guard hal.objectReadable, process.audioObjectID == hal.currentObjectID else { return nil }
                    return client(input: hal.inputRunning)
                }
            },
            reacquireClients: { pids in
                reacquireAttempts += 1
                guard pids.contains(pid), hal.processAlive, hal.objectReadable, hal.currentObjectID != nil else {
                    return []
                }
                return [client(input: hal.inputRunning)]
            },
            processLiveness: { _ in hal.processAlive },
            reacquireThrottle: 0,
            staleRecoveryWindow: wideRecoveryWindow
        )
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in
                processes.compactMap { process in
                    guard hal.objectReadable, process.audioObjectID == hal.currentObjectID else { return nil }
                    return client(input: hal.inputRunning)
                }
            },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in hal.processAlive }
        )

        // Discovery seeds the tracked list with the running client.
        _ = await service.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        var snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.count == 1)
        let running = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: now
        )
        #expect(running.input == .running)

        // The huddle ends: the input flag flips and one property read fails at
        // the same moment, so the tracked refresh loses the client. The mic
        // evidence is gone from here on, so every poll arrives with a nil
        // episode, and the tracked refresh must still run without it.
        hal.inputRunning = false
        hal.objectReadable = false
        let firstPoll = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: nil, onChange: { }
        )
        #expect(firstPoll.startedRefresh)
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.isEmpty)
        #expect(reacquireAttempts == 1)

        // The read recovers on a later poll, still with no mic evidence, and
        // the re-acquisition brings the client back with its released flag.
        hal.objectReadable = true
        let secondPoll = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: nil, onChange: { }
        )
        #expect(secondPoll.startedRefresh)
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.count == 1)
        #expect(snapshot.first?.isRunningInput == false)
        #expect(reacquireAttempts == 2)

        let releasedAt = now.addingTimeInterval(2)
        let released = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: releasedAt
        )
        #expect(released.input == .released)
        #expect(released.inputReleasedSince == releasedAt)

        let laterAt = releasedAt.addingTimeInterval(4)
        let later = await reader.read(
            source: source, trackedProcesses: snapshot, sensorSnapshot: .empty, now: laterAt
        )
        let rule = MeetingCallEndPolicy.rule(
            for: source, trackedClientAvailable: later.trackedClientAvailable
        )
        let decision = MeetingCallEndPolicy.decide(
            signals: later, rule: rule, grace: grace, now: laterAt
        )
        #expect(decision.reason?.signal == .inputRelease)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .stopNow)
    }

    @Test("a stale entry past the recovery window is dropped and stops the re-acquire enumeration")
    func staleEntryExpiresOutsideRecoveryWindow() async throws {
        final class HAL {
            var objectPresent = true
            var processAlive = true
        }
        let hal = HAL()
        let pid = getpid()
        let client = AudioProcessActivity(
            audioObjectID: 77,
            pid: pid,
            bundleID: "com.tinyspeck.slackmacgap",
            appName: "Slack",
            isRunningInput: true,
            isRunningOutput: true,
            deviceIDs: []
        )
        var reacquireAttempts = 0
        let service = AudioAttributionService(
            collect: { tracked in
                guard let tracked else { return hal.objectPresent ? [client] : [] }
                return tracked.compactMap { hal.objectPresent ? $0 : nil }
            },
            reacquireClients: { _ in
                reacquireAttempts += 1
                return []
            },
            processLiveness: { _ in hal.processAlive },
            reacquireThrottle: 0,
            staleRecoveryWindow: 0.05
        )

        // Discovery seeds the tracked list with the running client.
        _ = await service.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        var snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.count == 1)

        // The object vanishes while the process lives: the entry goes stale
        // and one re-acquire attempt runs inside the recovery window.
        hal.objectPresent = false
        let firstPoll = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: nil, onChange: { }
        )
        #expect(firstPoll.startedRefresh)
        await service.waitForObservation()
        #expect(reacquireAttempts == 1)

        // Past the window the next pass drops the entry without enumerating,
        // and no later poll enumerates again while the process stays open.
        try await Task.sleep(for: .milliseconds(80))
        for _ in 0..<2 {
            _ = await service.activeInputProcesses(
                refreshFull: false, refreshTracked: true, episode: nil, onChange: { }
            )
            await service.waitForObservation()
        }
        #expect(reacquireAttempts == 1)
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.isEmpty)
    }

    @Test("a re-acquired activity that does not match the stale process identity is not merged")
    func reacquireRefusesMismatchedIdentity() async {
        final class HAL {
            var objectPresent = true
            var reacquireReturns: [AudioProcessActivity] = []
        }
        let hal = HAL()
        let pid = getpid()
        func client(startTime: TimeInterval?, bundleID: String = "com.tinyspeck.slackmacgap") -> AudioProcessActivity {
            AudioProcessActivity(
                audioObjectID: 77,
                pid: pid,
                bundleID: bundleID,
                appName: "Slack",
                isRunningInput: true,
                isRunningOutput: true,
                deviceIDs: [],
                processStartTime: startTime
            )
        }
        let service = AudioAttributionService(
            collect: { tracked in
                guard let tracked else { return hal.objectPresent ? [client(startTime: 1000)] : [] }
                return tracked.compactMap { hal.objectPresent ? $0 : nil }
            },
            reacquireClients: { _ in hal.reacquireReturns },
            processLiveness: { _ in true },
            reacquireThrottle: 0,
            staleRecoveryWindow: wideRecoveryWindow
        )

        // Discovery seeds the tracked list with the client at start time 1000.
        _ = await service.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        var snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.count == 1)

        // The object vanishes while the process lives: the entry goes stale
        // and the first re-acquire finds nothing.
        hal.objectPresent = false
        _ = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.isEmpty)

        // A re-acquired activity whose start time belongs to another process
        // that reused the pid is not merged into the tracked list.
        hal.reacquireReturns = [client(startTime: 2000)]
        _ = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.isEmpty)

        // The same pid carrying another app's bundle is refused as well.
        hal.reacquireReturns = [client(startTime: 1000, bundleID: "com.example.unrelated")]
        _ = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.isEmpty)

        // The matching identity merges again, which also proves the refused
        // merges left the stale entry in place for a later pass.
        hal.reacquireReturns = [client(startTime: 1000)]
        _ = await service.activeInputProcesses(
            refreshFull: false, refreshTracked: true, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        snapshot = await service.trackedProcessesSnapshot()
        #expect(snapshot.count == 1)
        #expect(snapshot.first?.processStartTime == 1000)
    }

    @Test("the default service wiring scans, refreshes and re-acquires through the collector")
    func defaultServiceWiringRunsTheCollector() async throws {
        // Only the CoreAudio property reads are synthetic. The scan, the tracked
        // refresh, the re-acquire and the process liveness are the defaults.
        final class Host {
            var objectID: AudioObjectID = 77
            var inputRunning = true
        }
        let host = Host()
        let service = AudioAttributionService(
            reacquireThrottle: 0,
            makeCollector: {
                AudioProcessAttributionCollector(
                    boolPropertyOverride: { _, object in object == host.objectID ? host.inputRunning : nil },
                    pidPropertyOverride: { object in object == host.objectID ? getpid() : nil },
                    processObjectIDsOverride: { [host.objectID] }
                )
            }
        )
        func poll(full: Bool) async throws -> AudioProcessActivity {
            let result = await service.activeInputProcesses(
                refreshFull: full, refreshTracked: !full, episode: full ? .unattributedMic : nil, onChange: { }
            )
            #expect(result.startedRefresh)
            await service.waitForObservation()
            let snapshot = await service.trackedProcessesSnapshot()
            #expect(snapshot.count == 1)
            return try #require(snapshot.first)
        }

        let scanned = try await poll(full: true)
        #expect(scanned.audioObjectID == 77)
        #expect(scanned.pid == getpid())
        #expect(scanned.isRunningInput)
        #expect(scanned.processStartTime == ProcessIdentity.processStartTime(forPID: getpid()))
        #expect(scanned.processStartTime != nil)

        // The tracked refresh reads the input flag of the retained object.
        host.inputRunning = false
        #expect(try await !poll(full: false).isRunningInput)

        // A recreated object loses the retained one, and the default re-acquire
        // finds it again for the same live process.
        host.objectID = 78
        let reacquired = try await poll(full: false)
        #expect(reacquired.audioObjectID == 78)
        #expect(!reacquired.isRunningInput)
    }

    @Test("a re-acquired client without a remembered start time merges only when it ran before the loss")
    func reacquireWithoutRememberedStartTime() async {
        final class HAL {
            var objectPresent = true
            var foundStartTime: TimeInterval?
        }
        let hal = HAL()
        func client(startTime: TimeInterval?) -> AudioProcessActivity {
            AudioProcessActivity(
                audioObjectID: 77, pid: getpid(), bundleID: "com.tinyspeck.slackmacgap", appName: "Slack",
                isRunningInput: true, isRunningOutput: true, deviceIDs: [], processStartTime: startTime
            )
        }
        let service = AudioAttributionService(
            collect: { tracked in
                guard hal.objectPresent else { return [] }
                return tracked ?? [client(startTime: nil)]
            },
            reacquireClients: { _ in [client(startTime: hal.foundStartTime)] },
            processLiveness: { _ in true },
            reacquireThrottle: 0,
            staleRecoveryWindow: wideRecoveryWindow
        )
        func pollCount() async -> Int {
            _ = await service.activeInputProcesses(
                refreshFull: false, refreshTracked: true, episode: nil, onChange: { }
            )
            await service.waitForObservation()
            return await service.trackedProcessesSnapshot().count
        }
        _ = await service.activeInputProcesses(
            refreshFull: true, refreshTracked: false, episode: .unattributedMic, onChange: { }
        )
        await service.waitForObservation()
        hal.objectPresent = false

        // Two unread start times prove nothing, and a process that started
        // after the loss is another one that took the pid.
        #expect(await pollCount() == 0)
        hal.foundStartTime = Date().timeIntervalSince1970 + 60
        #expect(await pollCount() == 0)
        // A process that already ran when the client was lost is the client.
        hal.foundStartTime = Date().timeIntervalSince1970 - 3600
        #expect(await pollCount() == 1)
    }

    @Test("a tracked refresh wakes the evaluation only when it changed something")
    func unchangedTrackedRefreshStaysQuiet() async {
        final class HAL {
            var inputRunning = true
        }
        let hal = HAL()
        func client() -> AudioProcessActivity {
            AudioProcessActivity(
                audioObjectID: 77, pid: getpid(), bundleID: "com.tinyspeck.slackmacgap", appName: "Slack",
                isRunningInput: hal.inputRunning, isRunningOutput: true, deviceIDs: [], processStartTime: 1000
            )
        }
        actor Wakes {
            private(set) var count = 0
            func add() { count += 1 }
        }
        let wakes = Wakes()
        let service = AudioAttributionService(collect: { _ in [client()] }, processLiveness: { _ in true })
        func poll(full: Bool) async -> Int {
            _ = await service.activeInputProcesses(
                refreshFull: full, refreshTracked: !full, episode: .unattributedMic, onChange: { await wakes.add() }
            )
            await service.waitForObservation()
            return await wakes.count
        }
        #expect(await poll(full: true) == 1)
        #expect(await poll(full: false) == 1)
        hal.inputRunning = false
        #expect(await poll(full: false) == 2)
    }
}

private extension MeetingCandidate {
    func asAutoStopSource() -> MeetingAutoStopSource {
        MeetingAutoStopSource(candidate: self)
    }
}
