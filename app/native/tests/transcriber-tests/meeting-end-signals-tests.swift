// ───────────────────────────────────────────────────────────────
// MODULE: Meeting End Signal Reader Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CoreAudio
import Darwin
import Foundation
import Testing
@testable import TranscriberApp

@Suite("MeetingEndSignalReader")
struct MeetingEndSignalReaderTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let grace: TimeInterval = 3

    private func makeSource(bundle: String?, url: String? = nil) -> MeetingAutoStopSource {
        MeetingCandidate(
            id: url ?? bundle ?? "device",
            platform: .unknown,
            appName: bundle ?? "Device",
            url: url,
            evidence: url == nil ? [.audioInputProcess] : [.browserURL, .audioInputProcess],
            startedAt: now,
            meetingTitle: nil,
            sourceBundleID: bundle
        ).asEndSignalAutoStopSource()
    }

    private func tracked(
        _ bundleID: String,
        pid: pid_t = 4242,
        objectID: AudioObjectID = 77,
        input: Bool,
        output: Bool = true,
        startTime: TimeInterval? = nil
    ) -> AudioProcessActivity {
        AudioProcessActivity(
            audioObjectID: objectID,
            pid: pid,
            bundleID: bundleID,
            appName: "Client",
            isRunningInput: input,
            isRunningOutput: output,
            deviceIDs: [],
            processStartTime: startTime
        )
    }

    @Test("a tracked client that quits after running input reads as released, not unknown")
    func quitClientReadsReleased() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class State { var alive = true }
        let state = State()
        let client = tracked("com.tinyspeck.slackmacgap", input: true)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in
                state.alive ? processes : []
            },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in false }
        )
        let running = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        #expect(running.input == .running)
        #expect(running.trackedClientAvailable)

        state.alive = false
        let quitAt = now.addingTimeInterval(2)
        let quit = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: quitAt
        )
        #expect(quit.input == .released)
        #expect(quit.trackedClientAvailable)
        #expect(quit.inputObservedRunning)
        #expect(quit.inputReleasedSince == quitAt)

        // The attribution service prunes the vanished object out of its
        // tracked list, so the next poll arrives with an empty list and the
        // release must still hold with its original timer.
        let pruned = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty,
            now: quitAt.addingTimeInterval(1)
        )
        #expect(pruned.input == .released)
        #expect(pruned.trackedClientAvailable)
        #expect(pruned.inputReleasedSince == quitAt)
    }

    @Test("a browser client that quits reads as released for the armed room source")
    func quitBrowserClientReadsReleased() async {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        final class State { var alive = true }
        let state = State()
        let client = tracked("com.google.Chrome", input: true)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in state.alive ? processes : [] },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in false }
        )
        _ = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        state.alive = false
        let quit = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty,
            now: now.addingTimeInterval(2)
        )
        #expect(quit.input == .released)
        #expect(quit.trackedClientAvailable)
        let pruned = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty,
            now: now.addingTimeInterval(3)
        )
        #expect(pruned.input == .released)
        #expect(pruned.trackedClientAvailable)
    }

    @Test("a release timer survives the client object disappearing afterwards")
    func releaseTimerSurvivesObjectLoss() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class State { var mode = "running" }
        let state = State()
        let client = tracked("com.tinyspeck.slackmacgap", input: true)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in
                switch state.mode {
                case "running": return processes
                case "idle":
                    return processes.map {
                        AudioProcessActivity(
                            audioObjectID: $0.audioObjectID, pid: $0.pid, bundleID: $0.bundleID,
                            appName: $0.appName, isRunningInput: false,
                            isRunningOutput: $0.isRunningOutput, deviceIDs: $0.deviceIDs
                        )
                    }
                default: return []
                }
            },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in false }
        )
        _ = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        state.mode = "idle"
        let released = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty,
            now: now.addingTimeInterval(2)
        )
        #expect(released.input == .released)
        #expect(released.inputReleasedSince == now.addingTimeInterval(2))

        // The service prunes the lost object, so the next poll arrives empty.
        state.mode = "gone"
        let gone = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty,
            now: now.addingTimeInterval(4)
        )
        #expect(gone.input == .released)
        #expect(gone.inputReleasedSince == now.addingTimeInterval(2))
    }

    @Test("a client that never ran input stays unknown when it disappears")
    func neverRunningClientStaysUnknown() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        let client = tracked("com.tinyspeck.slackmacgap", input: false, output: true)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { _ in [] },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in false }
        )
        let signals = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        #expect(signals.input == .unknown)
        #expect(!signals.trackedClientAvailable)
    }

    @Test("a transient object loss with a live process never arms a release")
    func transientDropWithLiveProcessStaysUnknown() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class State { var drop = false }
        let state = State()
        let client = tracked("com.tinyspeck.slackmacgap", input: true)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in state.drop ? [] : processes },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in true }
        )
        _ = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        state.drop = true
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
        state.drop = false
        let live = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty,
            now: now.addingTimeInterval(3)
        )
        #expect(live.input == .running)
        #expect(live.inputReleasedSince == nil)
    }

    @Test("an unreadable assertion or room keeps its unknown timer until the signal reads again")
    func unknownSignalTimers() async {
        final class State {
            var assertion: Bool?
            var room: Bool?
        }
        let state = State()
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { $0 },
            readAssertion: { _ in state.assertion },
            readRoomPresence: { _ in state.room }
        )
        let first = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty, now: now
        )
        #expect(first.assertion == .unknown)
        #expect(first.assertionUnknownSince == now)
        #expect(first.room == .unknown)
        #expect(first.roomUnknownSince == now)

        state.assertion = true
        state.room = true
        let secondAt = now.addingTimeInterval(5)
        let second = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty, now: secondAt
        )
        #expect(second.assertion == .held)
        #expect(second.assertionUnknownSince == nil)
        #expect(second.room == .present)
        #expect(second.roomUnknownSince == nil)
    }

    @Test("a quit client past the grace ends the call through the end policy")
    func quitClientEndsCallThroughPolicy() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class State { var alive = true }
        let state = State()
        let client = tracked("com.tinyspeck.slackmacgap", input: true)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in state.alive ? processes : [] },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in false }
        )
        _ = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        state.alive = false
        let quitAt = now.addingTimeInterval(2)
        _ = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: quitAt
        )
        // The service prunes the vanished client, and the next poll through
        // the pruned list must still carry the release and its timer.
        let prunedAt = quitAt.addingTimeInterval(1)
        let signals = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty, now: prunedAt
        )
        #expect(signals.input == .released)
        let rule = MeetingCallEndPolicy.rule(
            for: source,
            trackedClientAvailable: signals.trackedClientAvailable
        )
        #expect(rule.sourceClass == .reliable)
        let decision = MeetingCallEndPolicy.decide(
            signals: signals, rule: rule, grace: grace, now: quitAt.addingTimeInterval(4)
        )
        #expect(decision.reason?.signal == .inputRelease)
        #expect(MeetingCallEndPolicy.action(decision: decision, rule: rule, autoStopEnabled: true) == .stopNow)
    }

    @Test("the default tracked refresh wiring reads an unreadable object as unknown")
    func defaultRefreshWiringReadsUnreadableObjectAsUnknown() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        // An object id no CoreAudio object holds, so the real collector's
        // property reads fail on any host and the entry must be dropped.
        let bogus = tracked(
            "com.tinyspeck.slackmacgap", pid: getpid(), objectID: 0x7FFFFF01, input: true
        )
        let reader = MeetingEndSignalReader(
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { _ in true }
        )
        let signals = await reader.read(
            source: source, trackedProcesses: [bogus], sensorSnapshot: .empty, now: now
        )
        #expect(signals.input == .unknown)
        #expect(!signals.trackedClientAvailable)
        #expect(signals.inputReleasedSince == nil)
    }

    @Test("a browser helper bundle id belongs to the browser source")
    func browserHelperBundleMatchesSource() async {
        let source = makeSource(bundle: "com.example.Browser", url: "meet.google.com/aaa-bbbb-ccc")
        let helper = tracked("com.example.Browser.helper", input: true)
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { $0 },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil }
        )
        let signals = await reader.read(
            source: source, trackedProcesses: [helper], sensorSnapshot: .empty, now: now
        )
        #expect(signals.trackedClientAvailable)
        #expect(signals.input == .running)
    }

    @Test("a remembered client hands its process identity to the liveness probe")
    func rememberedClientHandsIdentityToLivenessProbe() async {
        let source = makeSource(bundle: "com.tinyspeck.slackmacgap")
        final class State { var alive = true }
        let state = State()
        let client = tracked("com.tinyspeck.slackmacgap", input: true, startTime: 1_800_000_000)
        var probed: ProcessIdentity?
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { processes in state.alive ? processes : [] },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            processLiveness: { identity in
                probed = identity
                return false
            }
        )
        let running = await reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        #expect(running.input == .running)

        // The object vanishes and the probe proves the remembered process
        // gone. It must receive the remembered identity, so a pid that was
        // reused by a process with another start time reads as gone too.
        state.alive = false
        let quit = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty,
            now: now.addingTimeInterval(1)
        )
        #expect(probed?.pid == client.pid)
        #expect(probed?.startTime == 1_800_000_000)
        #expect(quit.input == .released)
        #expect(quit.trackedClientAvailable)
    }

    @Test("a client first seen without a start time is remembered once, with the time that was read later")
    func laterStartTimeReplacesUnreadIdentity() async {
        let bundleID = "com.tinyspeck.slackmacgap"
        let source = makeSource(bundle: bundleID)
        final class State { var clients: [AudioProcessActivity] = [] }
        let state = State()
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { _ in state.clients },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in nil },
            // Another process took the pid: a known start time proves the
            // client gone, an unread one cannot.
            processLiveness: { $0.startTime == nil }
        )
        let retained = tracked(bundleID, input: true)
        for (offset, startTime) in [(0.0, nil), (1.0, 1000.0)] as [(TimeInterval, TimeInterval?)] {
            state.clients = [tracked(bundleID, input: true, startTime: startTime)]
            let running = await reader.read(
                source: source, trackedProcesses: [retained], sensorSnapshot: .empty,
                now: now.addingTimeInterval(offset)
            )
            #expect(running.input == .running)
        }
        state.clients = []
        let quit = await reader.read(
            source: source, trackedProcesses: [retained], sensorSnapshot: .empty,
            now: now.addingTimeInterval(2)
        )
        #expect(quit.input == .released)
        #expect(quit.trackedClientAvailable)
    }

    @Test("a reset from a separate task while a probe is suspended invalidates the read")
    func resetFromSeparateTaskInvalidatesInFlightRead() async {
        let source = makeSource(bundle: "com.google.Chrome", url: "meet.google.com/aaa-bbbb-ccc")
        let client = tracked("com.google.Chrome", input: true)

        /// Holds the room probe until the test opens it, and signals the moment
        /// the probe is inside, so the reset lands while the read is suspended.
        final class ProbeGate: @unchecked Sendable {
            private let lock = NSLock()
            private var waiter: CheckedContinuation<Void, Never>?
            private var opened = false
            var onEnter: (() -> Void)?

            func wait() async {
                onEnter?()
                await withCheckedContinuation { continuation in
                    lock.lock()
                    if opened {
                        lock.unlock()
                        continuation.resume()
                    } else {
                        waiter = continuation
                        lock.unlock()
                    }
                }
            }

            func open() {
                lock.lock()
                opened = true
                let waiter = waiter
                self.waiter = nil
                lock.unlock()
                waiter?.resume()
            }
        }
        let gate = ProbeGate()
        let entered = AsyncStream<Void>.makeStream()
        gate.onEnter = { entered.continuation.yield(()) }
        let reader = MeetingEndSignalReader(
            refreshTrackedProcesses: { $0 },
            readAssertion: { _ in nil },
            readRoomPresence: { _ in
                await gate.wait()
                return false
            },
            processLiveness: { _ in true }
        )

        // The read suspends inside the room probe, and a separate task resets
        // the reader there, the way a recording stop lands mid-read.
        async let stale = reader.read(
            source: source, trackedProcesses: [client], sensorSnapshot: .empty, now: now
        )
        for await _ in entered.stream { break }
        await reader.reset()
        gate.open()
        let staleSignals = await stale
        #expect(!staleSignals.hasObservation)

        // The reset cleared the session state, and the interrupted read must
        // not write its observations back into it.
        let fresh = await reader.read(
            source: source, trackedProcesses: [], sensorSnapshot: .empty,
            now: now.addingTimeInterval(1)
        )
        #expect(!fresh.inputObservedRunning)
        #expect(fresh.inputReleasedSince == nil)
        #expect(!fresh.roomObservedPresent)
        #expect(fresh.roomGoneSince == nil)
    }
}

private extension MeetingCandidate {
    func asEndSignalAutoStopSource() -> MeetingAutoStopSource {
        MeetingAutoStopSource(candidate: self)
    }
}
