// ───────────────────────────────────────────────────────────────
// MODULE: Audio Process Attribution Collector
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import CoreAudio
import Darwin
import Foundation

// MARK: - 2. AUDIO PROCESS ACTIVITY
struct AudioProcessActivity: Equatable {
    let audioObjectID: AudioObjectID?
    let pid: pid_t
    let bundleID: String
    let appName: String
    let isRunningInput: Bool
    let isRunningOutput: Bool
    let deviceIDs: [AudioObjectID]
    let processStartTime: TimeInterval?

    init(
        audioObjectID: AudioObjectID? = nil,
        pid: pid_t,
        bundleID: String,
        appName: String,
        isRunningInput: Bool,
        isRunningOutput: Bool,
        deviceIDs: [AudioObjectID] = [],
        processStartTime: TimeInterval? = nil
    ) {
        self.audioObjectID = audioObjectID
        self.pid = pid
        self.bundleID = bundleID
        self.appName = appName
        self.isRunningInput = isRunningInput
        self.isRunningOutput = isRunningOutput
        self.deviceIDs = deviceIDs
        self.processStartTime = processStartTime
    }
}

// MARK: - 3. PROCESS IDENTITY
/// The identity of one process behind a pid. A pid alone can be reused after
/// the original process quits, so a remembered client counts as the same
/// process only while its start time still matches.
struct ProcessIdentity: Equatable, Sendable {
    let pid: pid_t
    let startTime: TimeInterval?
    let bundleID: String?

    init(pid: pid_t, startTime: TimeInterval?, bundleID: String? = nil) {
        self.pid = pid
        self.startTime = startTime
        self.bundleID = bundleID
    }

    /// Tolerance for comparing two reads of one process start time.
    static let startTimeTolerance: TimeInterval = 0.001

    /// Seconds since 1970 when the process started, read through proc_pidinfo.
    /// Nil when the process is gone or the read fails, which callers treat as
    /// unverifiable rather than as a mismatch.
    static func processStartTime(forPID pid: pid_t) -> TimeInterval? {
        guard case .known(let startTime) = readStartTime(forPID: pid) else { return nil }
        return startTime
    }

    /// What one read of a pid's start time found. The kernel tells a pid that
    /// no live process holds apart from a pid another user's process holds, and
    /// both say more about a remembered process than a plain missing value.
    enum StartTimeRead: Equatable {
        case known(TimeInterval)
        case noProcess
        case notPermitted
        case failed
    }

    static func readStartTime(forPID pid: pid_t) -> StartTimeRead {
        guard pid > 0 else { return .failed }
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        errno = 0
        let written = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size)
        let code = errno
        guard written == size else {
            switch code {
            case ESRCH: return .noProcess
            case EPERM: return .notPermitted
            default: return .failed
            }
        }
        return .known(TimeInterval(info.pbi_start_tvsec) + TimeInterval(info.pbi_start_tvusec) / 1_000_000)
    }

    /// How two recorded start times compare. Two known times compare within
    /// the tolerance, any unread side is unverifiable rather than a mismatch,
    /// and the caller decides what an unverifiable identity may prove.
    enum StartTimeComparison: Equatable {
        case same
        case different
        case unverifiable
    }

    static func compareStartTimes(_ lhs: TimeInterval?, _ rhs: TimeInterval?) -> StartTimeComparison {
        switch (lhs, rhs) {
        case (let left?, let right?):
            return abs(left - right) < startTimeTolerance ? .same : .different
        default:
            return .unverifiable
        }
    }

    /// Whether the remembered process still runs. A pid of zero or less names
    /// no process, so there is nothing to disprove and it stays alive.
    var isRunning: Bool {
        guard pid > 0 else { return true }
        return matchesCurrentProcess(
            startTime: Self.readStartTime(forPID: pid),
            bundleID: NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
        )
    }

    /// Whether the process that holds the pid now can still be the remembered
    /// one. A process that quit but was not reaped yet reports no process, and
    /// a process whose start time was readable before cannot become another
    /// user's, so both prove the remembered process gone. Any other missing
    /// value is unverifiable, and then only a different app behind the pid
    /// proves it gone.
    func matchesCurrentProcess(startTime current: StartTimeRead, bundleID currentBundleID: String?) -> Bool {
        switch (current, startTime) {
        case (.noProcess, _), (.notPermitted, .some):
            return false
        case (.known(let currentStartTime), let startTime?):
            return Self.compareStartTimes(currentStartTime, startTime) == .same
        case (.known, nil), (.notPermitted, nil), (.failed, _):
            guard let bundleID, let currentBundleID,
                  !bundleID.hasPrefix(Self.unresolvedBundlePrefix) else { return true }
            return MeetingAutoStopPolicy.bundleIDsReferToSameApp(currentBundleID, bundleID)
        }
    }

    /// Stands in for the bundle id of a process that has none, so it names no
    /// app a later read could be compared with.
    static let unresolvedBundlePrefix = "pid:"
}

// MARK: - 4. AUDIO PROCESS ATTRIBUTION COLLECTOR
final class AudioProcessAttributionCollector {
    private let boolPropertyOverride: ((AudioObjectPropertySelector, AudioObjectID) -> Bool?)?
    private let pidPropertyOverride: ((AudioObjectID) -> pid_t?)?
    private let processObjectIDsOverride: (() -> [AudioObjectID])?

    init(
        boolPropertyOverride: ((AudioObjectPropertySelector, AudioObjectID) -> Bool?)? = nil,
        pidPropertyOverride: ((AudioObjectID) -> pid_t?)? = nil,
        processObjectIDsOverride: (() -> [AudioObjectID])? = nil
    ) {
        self.boolPropertyOverride = boolPropertyOverride
        self.pidPropertyOverride = pidPropertyOverride
        self.processObjectIDsOverride = processObjectIDsOverride
    }
    func activeInputProcesses() -> [AudioProcessActivity] {
        processObjectIDs().compactMap { processID in
            guard let isRunningInput = boolProperty(kAudioProcessPropertyIsRunningInput, objectID: processID),
                  isRunningInput else {
                return nil
            }
            guard let pid = pidProperty(objectID: processID),
                  pid > 0 else { return nil }

            let bundleID = stringProperty(kAudioProcessPropertyBundleID, objectID: processID)
                ?? NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
                ?? "\(ProcessIdentity.unresolvedBundlePrefix)\(pid)"
            let appName = NSRunningApplication(processIdentifier: pid)?.localizedName
                ?? MeetingCandidateResolver.browserApps[bundleID]
                ?? MeetingCandidateResolver.dedicatedApps[bundleID]?.name
                ?? bundleID

            return AudioProcessActivity(
                audioObjectID: processID,
                pid: pid,
                bundleID: bundleID,
                appName: appName,
                isRunningInput: true,
                isRunningOutput: boolProperty(kAudioProcessPropertyIsRunningOutput, objectID: processID) ?? false,
                deviceIDs: deviceIDsForInput(processID),
                processStartTime: ProcessIdentity.processStartTime(forPID: pid)
            )
        }
    }

    /// Every process object that belongs to one of the wanted pids, with its
    /// current input and output flags. Unlike the discovery list this keeps
    /// processes whose input stopped, so a client re-acquired after a tracking
    /// gap reads its real state instead of vanishing when the call ended
    /// during the gap. A process whose input flag cannot be read stays out,
    /// because an unread flag must never read as a release.
    func processActivities(pids: Set<pid_t>) -> [AudioProcessActivity] {
        processObjectIDs().compactMap { processID in
            guard let pid = pidProperty(objectID: processID),
                  pids.contains(pid) else { return nil }
            guard let isRunningInput = boolProperty(kAudioProcessPropertyIsRunningInput, objectID: processID) else {
                return nil
            }

            let bundleID = stringProperty(kAudioProcessPropertyBundleID, objectID: processID)
                ?? NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
                ?? "\(ProcessIdentity.unresolvedBundlePrefix)\(pid)"
            let appName = NSRunningApplication(processIdentifier: pid)?.localizedName
                ?? MeetingCandidateResolver.browserApps[bundleID]
                ?? MeetingCandidateResolver.dedicatedApps[bundleID]?.name
                ?? bundleID

            return AudioProcessActivity(
                audioObjectID: processID,
                pid: pid,
                bundleID: bundleID,
                appName: appName,
                isRunningInput: isRunningInput,
                isRunningOutput: boolProperty(kAudioProcessPropertyIsRunningOutput, objectID: processID) ?? false,
                deviceIDs: deviceIDsForInput(processID),
                processStartTime: ProcessIdentity.processStartTime(forPID: pid)
            )
        }
    }

    /// Rechecks only process objects retained by a previous full attribution
    /// pass. This avoids enumerating every CoreAudio process merely to observe
    /// an input/output transition on an already identified client.
    func refreshTrackedProcesses(_ processes: [AudioProcessActivity]) -> [AudioProcessActivity] {
        processes.compactMap { process in
            guard let objectID = process.audioObjectID,
                  pidProperty(objectID: objectID) == process.pid else {
                return nil
            }
            // A failed input read is not a released input. Dropping the entry
            // lets the reader consult process liveness, so a transient read
            // failure reads unknown while a real quit still reads released.
            guard let isRunningInput = boolProperty(kAudioProcessPropertyIsRunningInput, objectID: objectID) else {
                return nil
            }
            return AudioProcessActivity(
                audioObjectID: objectID,
                pid: process.pid,
                bundleID: process.bundleID,
                appName: process.appName,
                isRunningInput: isRunningInput,
                isRunningOutput: boolProperty(kAudioProcessPropertyIsRunningOutput, objectID: objectID)
                    ?? process.isRunningOutput,
                deviceIDs: process.deviceIDs,
                // The object still belongs to the pid, so a start time that
                // could not be read before can be filled in safely here.
                processStartTime: process.processStartTime
                    ?? ProcessIdentity.processStartTime(forPID: process.pid)
            )
        }
    }

    private func processObjectIDs() -> [AudioObjectID] {
        if let processObjectIDsOverride {
            return processObjectIDsOverride()
        }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &dataSize
        ) == noErr, dataSize > 0 else {
            return []
        }

        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        var ids = [AudioObjectID](repeating: AudioObjectID(kAudioObjectUnknown), count: count)
        guard AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &dataSize,
            &ids
        ) == noErr else {
            return []
        }
        return ids.filter { $0 != AudioObjectID(kAudioObjectUnknown) }
    }

    private func pidProperty(objectID: AudioObjectID) -> pid_t? {
        if let pidPropertyOverride {
            return pidPropertyOverride(objectID)
        }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyPID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var pid = pid_t(0)
        var dataSize = UInt32(MemoryLayout<pid_t>.size)
        guard AudioObjectGetPropertyData(
            objectID,
            &address,
            0,
            nil,
            &dataSize,
            &pid
        ) == noErr else {
            return nil
        }
        return pid
    }

    private func stringProperty(_ selector: AudioObjectPropertySelector, objectID: AudioObjectID) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: CFString?
        var dataSize = UInt32(MemoryLayout<CFString?>.size)
        guard AudioObjectGetPropertyData(
            objectID,
            &address,
            0,
            nil,
            &dataSize,
            &value
        ) == noErr else {
            return nil
        }
        return value as String?
    }

    private func boolProperty(_ selector: AudioObjectPropertySelector, objectID: AudioObjectID) -> Bool? {
        if let boolPropertyOverride {
            return boolPropertyOverride(selector, objectID)
        }
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: UInt32 = 0
        var dataSize = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(
            objectID,
            &address,
            0,
            nil,
            &dataSize,
            &value
        ) == noErr else {
            return nil
        }
        return value != 0
    }

    private func deviceIDsForInput(_ objectID: AudioObjectID) -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyDevices,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(objectID, &address, 0, nil, &dataSize) == noErr,
              dataSize > 0 else {
            return []
        }

        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        var ids = [AudioObjectID](repeating: AudioObjectID(kAudioObjectUnknown), count: count)
        guard AudioObjectGetPropertyData(objectID, &address, 0, nil, &dataSize, &ids) == noErr else {
            return []
        }
        return ids.filter { $0 != AudioObjectID(kAudioObjectUnknown) }
    }
}
