// ───────────────────────────────────────────────────────────────
// MODULE: Meeting End Signals
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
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
final class MeetingEndSignalReader {
    typealias TrackedRefresh = ([AudioProcessActivity]) -> [AudioProcessActivity]
    typealias AssertionReader = (MeetingAssertionTarget) async -> Bool?
    typealias RoomPresenceReader = (MeetingAutoStopSource) async -> Bool?

    private let refreshTrackedProcesses: TrackedRefresh
    private let readAssertion: AssertionReader
    private let readRoomPresence: RoomPresenceReader
    private var inputObservedRunning = false
    private var assertionObservedHeld = false
    private var cameraObservedHeld = false
    private var roomObservedPresent = false
    private var inputReleasedSince: Date?
    private var assertionClearedSince: Date?
    private var cameraClearedSince: Date?
    private var roomGoneSince: Date?
    private(set) var trackedRecheckCount = 0
    private(set) var fullEnumerationCount = 0

    init(
        refreshTrackedProcesses: @escaping TrackedRefresh = { AudioProcessAttributionCollector().refreshTrackedProcesses($0) },
        readAssertion: @escaping AssertionReader = MeetingEndSignalReader.defaultAssertionRead,
        readRoomPresence: @escaping RoomPresenceReader = MeetingEndSignalReader.defaultRoomPresenceRead
    ) {
        self.refreshTrackedProcesses = refreshTrackedProcesses
        self.readAssertion = readAssertion
        self.readRoomPresence = readRoomPresence
    }

    func reset() {
        inputObservedRunning = false
        assertionObservedHeld = false
        cameraObservedHeld = false
        roomObservedPresent = false
        inputReleasedSince = nil
        assertionClearedSince = nil
        cameraClearedSince = nil
        roomGoneSince = nil
    }

    func read(
        source: MeetingAutoStopSource,
        trackedProcesses: [AudioProcessActivity],
        sensorSnapshot: SensorAttributionSnapshot,
        now: Date
    ) async -> MeetingEndSignals {
        var signals = MeetingEndSignals()
        signals.observedAt = now

        if trackedProcesses.isEmpty {
            signals.trackedClientAvailable = false
            signals.input = .unknown
        } else {
            trackedRecheckCount += 1
            let refreshed = refreshTrackedProcesses(trackedProcesses)
            let matching = refreshed.filter { process in
                Self.belongsToSource(process.bundleID, source: source)
            }
            signals.trackedClientAvailable = !matching.isEmpty
            if matching.isEmpty {
                signals.input = .unknown
            } else {
                signals.input = matching.contains(where: { $0.isRunningInput }) ? .running : .released
            }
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
        case .cleared:
            if assertionObservedHeld && assertionClearedSince == nil { assertionClearedSince = now }
        case .unknown:
            assertionClearedSince = nil
        }
        switch signals.camera {
        case .held:
            cameraObservedHeld = true
            cameraClearedSince = nil
        case .cleared:
            if cameraObservedHeld && cameraClearedSince == nil { cameraClearedSince = now }
        case .unknown:
            cameraClearedSince = nil
        }
        switch signals.room {
        case .present:
            roomObservedPresent = true
            roomGoneSince = nil
        case .gone:
            if roomObservedPresent && roomGoneSince == nil { roomGoneSince = now }
        case .unknown:
            roomGoneSince = nil
        }
        signals.inputObservedRunning = inputObservedRunning
        signals.assertionObservedHeld = assertionObservedHeld
        signals.cameraObservedHeld = cameraObservedHeld
        signals.roomObservedPresent = roomObservedPresent
        signals.inputReleasedSince = inputReleasedSince
        signals.assertionClearedSince = assertionClearedSince
        signals.cameraClearedSince = cameraClearedSince
        signals.roomGoneSince = roomGoneSince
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
        let runningApps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).compactMap { app -> RunningAppSnapshot? in
            RunningAppSnapshot(
                bundleID: bundleID,
                appName: app.localizedName ?? bundleID,
                processIdentifier: app.processIdentifier,
                isActive: app.isActive
            )
        }
        guard !runningApps.isEmpty else { return nil }
        let collector = BrowserMeetingActivityCollector()
        return collector.openRoomPresence(
            normalizedURL: normalized,
            browserBundleID: bundleID,
            runningApps: runningApps
        )
    }
}
