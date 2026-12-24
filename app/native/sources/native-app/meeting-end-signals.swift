// ───────────────────────────────────────────────────────────────
// MODULE: Meeting End Signals
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import CoreAudio
import Foundation

// MARK: - 2. MEETING END SIGNALS
/// One observation of the signals a call source can expose. An unavailable
/// observation stays unknown so it can never be read as an end.
struct MeetingEndSignals: Equatable {
    enum Input: Equatable { case unknown, running, released }
    enum Assertion: Equatable { case unknown, held, cleared }
    enum Camera: Equatable { case unknown, held, cleared }
    enum Room: Equatable { case unknown, present, gone }

    var input: Input = .unknown
    var assertion: Assertion = .unknown
    var camera: Camera = .unknown
    var room: Room = .unknown
    var trackedClientAvailable = false
    var sensorMicPositive = false
    var inputObservedRunning = false
    var assertionObservedHeld = false
    var cameraObservedHeld = false
    var roomObservedPresent = false
    var inputReleasedSince: Date?
    var assertionClearedSince: Date?
    var cameraClearedSince: Date?
    var roomGoneSince: Date?
    var assertionUnknownSince: Date?
    var cameraUnknownSince: Date?
    var roomUnknownSince: Date?
    var observedAt: Date?

    static let unavailable = MeetingEndSignals()

    var inputReleased: Bool { input == .released }
    var assertionCleared: Bool { assertion == .cleared }
    var cameraCleared: Bool { camera == .cleared }
    var roomGone: Bool { room == .gone }

    var hasObservation: Bool { observedAt != nil }
}

// MARK: - 3. MEETING END SIGNAL READER
/// Reads the armed source only. Tracked CoreAudio objects are refreshed in place;
/// this reader never walks every CoreAudio process while a recording runs.
///
/// The reader is an actor because `read` awaits its probes on the generic
/// executor while `reset` lands from the detector actor. Isolating the state
/// on one executor makes the generation check and the observe step atomic,
/// so a reset can never land between them and a stale read can never write
/// into the fresh session state.
actor MeetingEndSignalReader {
    typealias TrackedRefresh = ([AudioProcessActivity]) -> [AudioProcessActivity]
    typealias AssertionReader = (MeetingAssertionTarget) async -> Bool?
    typealias RoomPresenceReader = (MeetingAutoStopSource) async -> Bool?
    typealias ProcessLivenessProbe = (ProcessIdentity) -> Bool

    /// A source client observed running input, remembered by its CoreAudio
    /// object, process identity and bundle id so its later disappearance can
    /// read as the release it usually is instead of an unavailable signal.
    /// The start time tells a reused pid apart from the process that was
    /// remembered.
    private struct ObservedClient: Hashable {
        let audioObjectID: AudioObjectID?
        let pid: pid_t
        let startTime: TimeInterval?
        let bundleID: String

        init(_ process: AudioProcessActivity) {
            self.audioObjectID = process.audioObjectID
            self.pid = process.pid
            self.startTime = process.processStartTime
            self.bundleID = process.bundleID
        }
    }

    private let refreshTrackedProcesses: TrackedRefresh
    private let readAssertion: AssertionReader
    private let readRoomPresence: RoomPresenceReader
    private let processLiveness: ProcessLivenessProbe
    private let afterReset: (() async -> Void)?
    private var observedRunningClients: Set<ObservedClient> = []
    private var inputObservedRunning = false
    private var assertionObservedHeld = false
    private var cameraObservedHeld = false
    private var roomObservedPresent = false
    private var inputReleasedSince: Date?
    private var assertionClearedSince: Date?
    private var cameraClearedSince: Date?
    private var roomGoneSince: Date?
    private var assertionUnknownSince: Date?
    private var cameraUnknownSince: Date?
    private var roomUnknownSince: Date?
    private var generation = 0
    private(set) var trackedRecheckCount = 0
    private(set) var fullEnumerationCount = 0

    init(
        refreshTrackedProcesses: @escaping TrackedRefresh = { AudioProcessAttributionCollector().refreshTrackedProcesses($0) },
        readAssertion: @escaping AssertionReader = MeetingEndSignalReader.defaultAssertionRead,
        readRoomPresence: @escaping RoomPresenceReader = MeetingEndSignalReader.defaultRoomPresenceRead,
        processLiveness: @escaping ProcessLivenessProbe = { $0.isRunning },
        afterReset: (() async -> Void)? = nil
    ) {
        self.refreshTrackedProcesses = refreshTrackedProcesses
        self.readAssertion = readAssertion
        self.readRoomPresence = readRoomPresence
        self.processLiveness = processLiveness
        // Every caller suspends on a reset. A test holds that suspension open
        // to land another lifecycle change inside it.
        self.afterReset = afterReset
    }

    func reset() async {
        generation += 1
        observedRunningClients.removeAll()
        inputObservedRunning = false
        assertionObservedHeld = false
        cameraObservedHeld = false
        roomObservedPresent = false
        inputReleasedSince = nil
        assertionClearedSince = nil
        cameraClearedSince = nil
        roomGoneSince = nil
        assertionUnknownSince = nil
        cameraUnknownSince = nil
        roomUnknownSince = nil
        await afterReset?()
    }

    func read(
        source: MeetingAutoStopSource,
        trackedProcesses: [AudioProcessActivity],
        sensorSnapshot: SensorAttributionSnapshot,
        now: Date
    ) async -> MeetingEndSignals {
        let readGeneration = generation
        var signals = MeetingEndSignals()
        signals.observedAt = now

        var refreshed: [AudioProcessActivity] = []
        if !trackedProcesses.isEmpty {
            trackedRecheckCount += 1
            refreshed = refreshTrackedProcesses(trackedProcesses)
        }
        let matching = refreshed.filter { process in
            Self.belongsToSource(process.bundleID, source: source)
        }
        for process in matching where process.isRunningInput {
            let client = ObservedClient(process)
            // A client first seen without a start time is replaced once the
            // time is known, so the weaker identity cannot hold up its release.
            if client.startTime != nil {
                observedRunningClients = observedRunningClients.filter {
                    $0.startTime != nil || $0.pid != client.pid || $0.bundleID != client.bundleID
                }
            }
            observedRunningClients.insert(client)
        }
        if !matching.isEmpty {
            signals.trackedClientAvailable = true
            signals.input = matching.contains(where: { $0.isRunningInput }) ? .running : .released
        } else if rememberedClientsConfirmedGone(from: refreshed, source: source) {
            // A remembered client reads as released only when its process is
            // really gone. The attribution service prunes a vanished object
            // out of its tracked list, so this check also runs when the list
            // arrives empty; without it a quit would read unknown on the next
            // poll, degrade the rule and wipe the pending release timer. A
            // live process that merely lost its CoreAudio object stays
            // unknown, so a transient refresh miss cannot arm the release end.
            signals.trackedClientAvailable = true
            signals.input = .released
        } else {
            signals.trackedClientAvailable = false
            signals.input = .unknown
        }

        if let target = source.assertionTarget {
            if let present = await readAssertion(target) {
                signals.assertion = present ? .held : .cleared
            }
        }

        if let bundleID = source.sourceBundleID {
            if let observedAt = sensorSnapshot.observedAt {
                _ = observedAt
                signals.camera = sensorSnapshot.cameraBundleIDs.contains { attributed in
                    Self.sameApp(attributed, bundleID)
                } ? .held : .cleared
                signals.sensorMicPositive = sensorSnapshot.micBundleIDs.contains { attributed in
                    Self.sameApp(attributed, bundleID)
                }
            }
        }

        if source.normalizedURL != nil, source.sourceBundleID != nil,
           MeetingCandidateResolver.browserApps.keys.contains(where: { Self.sameApp($0, source.sourceBundleID ?? "") }) {
            if let present = await readRoomPresence(source) {
                signals.room = present ? .present : .gone
            }
        }

        // A reset that landed while a probe was in flight invalidates this
        // read: its observations belong to the session that was armed when it
        // started, so it returns unavailable without touching the fresh state
        // and can never reach the end policy as an end.
        guard readGeneration == generation, !Task.isCancelled else {
            return .unavailable
        }
        observe(&signals, now: now)
        return signals
    }

    private func observe(_ signals: inout MeetingEndSignals, now: Date) {
        switch signals.input {
        case .running:
            inputObservedRunning = true
            inputReleasedSince = nil
        case .released:
            if inputObservedRunning && inputReleasedSince == nil { inputReleasedSince = now }
        case .unknown:
            inputReleasedSince = nil
        }
        switch signals.assertion {
        case .held:
            assertionObservedHeld = true
            assertionClearedSince = nil
            assertionUnknownSince = nil
        case .cleared:
            assertionUnknownSince = nil
            if assertionObservedHeld && assertionClearedSince == nil { assertionClearedSince = now }
        case .unknown:
            assertionClearedSince = nil
            if assertionUnknownSince == nil { assertionUnknownSince = now }
        }
        switch signals.camera {
        case .held:
            cameraObservedHeld = true
            cameraClearedSince = nil
            cameraUnknownSince = nil
        case .cleared:
            cameraUnknownSince = nil
            if cameraObservedHeld && cameraClearedSince == nil { cameraClearedSince = now }
        case .unknown:
            cameraClearedSince = nil
            if cameraUnknownSince == nil { cameraUnknownSince = now }
        }
        switch signals.room {
        case .present:
            roomObservedPresent = true
            roomGoneSince = nil
            roomUnknownSince = nil
        case .gone:
            roomUnknownSince = nil
            if roomObservedPresent && roomGoneSince == nil { roomGoneSince = now }
        case .unknown:
            roomGoneSince = nil
            if roomUnknownSince == nil { roomUnknownSince = now }
        }
        signals.inputObservedRunning = inputObservedRunning
        signals.assertionObservedHeld = assertionObservedHeld
        signals.cameraObservedHeld = cameraObservedHeld
        signals.roomObservedPresent = roomObservedPresent
        signals.inputReleasedSince = inputReleasedSince
        signals.assertionClearedSince = assertionClearedSince
        signals.cameraClearedSince = cameraClearedSince
        signals.roomGoneSince = roomGoneSince
        signals.assertionUnknownSince = assertionUnknownSince
        signals.cameraUnknownSince = cameraUnknownSince
        signals.roomUnknownSince = roomUnknownSince
    }

    /// Every remembered same-app client has left the refreshed list and its
    /// process is really gone, which is the quit signature. A client whose
    /// process still runs may hold input on a recreated CoreAudio object, so
    /// its absence from the refreshed list alone never reads as a release.
    /// The liveness probe receives the remembered process identity, so a pid
    /// that was reused by another process reads as gone.
    private func rememberedClientsConfirmedGone(
        from refreshed: [AudioProcessActivity],
        source: MeetingAutoStopSource
    ) -> Bool {
        guard let sourceBundleID = source.sourceBundleID else { return false }
        let refreshedClients = Set(refreshed.map(ObservedClient.init))
        let vanished = observedRunningClients.filter { client in
            Self.sameApp(client.bundleID, sourceBundleID) && !refreshedClients.contains(client)
        }
        guard !vanished.isEmpty else { return false }
        return vanished.allSatisfy { client in
            !processLiveness(ProcessIdentity(
                pid: client.pid, startTime: client.startTime, bundleID: client.bundleID
            ))
        }
    }

    private static func belongsToSource(_ bundleID: String, source: MeetingAutoStopSource) -> Bool {
        guard let sourceBundle = source.sourceBundleID else { return false }
        return sameApp(bundleID, sourceBundle)
    }

    private static func sameApp(_ lhs: String, _ rhs: String) -> Bool {
        let left = lhs.lowercased()
        let right = rhs.lowercased()
        return left == right || left.hasPrefix("\(right).") || right.hasPrefix("\(left).")
    }

    static func defaultAssertionRead(_ target: MeetingAssertionTarget) async -> Bool? {
        await Task.detached(priority: .utility) {
            let roots = target.bundleIDs.flatMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0) }
                .compactMap { app -> (pid_t, String)? in
                    guard let path = app.bundleURL?.path else { return nil }
                    return (app.processIdentifier, path)
                }
            guard !roots.isEmpty else { return nil }
            return MeetingAssertionReader.hasAssertion(target: target, roots: roots)
        }.value
    }

    static func defaultRoomPresenceRead(_ source: MeetingAutoStopSource) async -> Bool? {
        guard let normalized = source.normalizedURL,
              let bundleID = source.sourceBundleID else { return nil }
        // The walk waits for replies of the browser, so it never holds the reader's own executor.
        return await Task.detached(priority: .utility) {
            let runningApps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).map { app in
                RunningAppSnapshot(
                    bundleID: bundleID,
                    appName: app.localizedName ?? bundleID,
                    processIdentifier: app.processIdentifier,
                    isActive: app.isActive
                )
            }
            guard !runningApps.isEmpty else { return nil }
            return BrowserMeetingActivityCollector().openRoomPresence(
                normalizedURL: normalized,
                browserBundleID: bundleID,
                runningApps: runningApps
            )
        }.value
    }
}
