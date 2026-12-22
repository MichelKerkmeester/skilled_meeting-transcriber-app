// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Signal Probe
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import ApplicationServices
import CoreAudio
import Darwin
import Foundation
import IOKit.pwr_mgt

// MARK: - 2. MIC CLIENT SAMPLE
public struct MeetingSignalMicClient: Equatable, Encodable {
    public let pid: Int32
    public let bundleID: String
    public let isRunningInput: Bool
    public let isRunningOutput: Bool
    public let deviceCount: Int
}

// MARK: - 3. SIGNAL SAMPLE
/// One diagnostic row for a source. It holds no meeting title, no room URL
/// text and no file path, so it can be pasted into the packet safely.
public struct MeetingSignalSample: Equatable, Encodable {
    public let time: String
    public let bundle: String?
    public let assertions: [String]
    public let micClients: [MeetingSignalMicClient]
    public let cameraBundleIDs: [String]
    public let room: String
    public let defaultOutputRunning: Bool?
}

// MARK: - 4. SIGNAL PROBE
public struct MeetingSignalProbe {
    var readAssertionNames: (String?) -> [String]
    var readMicClients: () -> [MeetingSignalMicClient]
    var readCameraBundleIDs: () -> [String]
    var readRoomState: (String?) -> String
    var readDefaultOutputRunning: () -> Bool?

    public func sample(bundle: String?, now: Date = Date()) -> MeetingSignalSample {
        MeetingSignalSample(
            time: ISO8601DateFormatter().string(from: now),
            bundle: bundle,
            assertions: readAssertionNames(bundle).sorted(),
            micClients: readMicClients().sorted { $0.pid < $1.pid },
            cameraBundleIDs: readCameraBundleIDs().sorted(),
            room: readRoomState(bundle),
            defaultOutputRunning: readDefaultOutputRunning()
        )
    }

    public static func live() -> MeetingSignalProbe {
        MeetingSignalProbe(
            readAssertionNames: { bundle in MeetingSignalProbe.liveAssertionNames(bundle: bundle) },
            readMicClients: {
                AudioProcessAttributionCollector().activeInputProcesses().map { process in
                    MeetingSignalMicClient(
                        pid: process.pid,
                        bundleID: process.bundleID,
                        isRunningInput: process.isRunningInput,
                        isRunningOutput: process.isRunningOutput,
                        deviceCount: process.deviceIDs.count
                    )
                }
            },
            readCameraBundleIDs: {
                ControlCenterSensorAttributionMonitor(initialSnapshot: .empty).snapshot().cameraBundleIDs.map { $0 }
            },
            readRoomState: { bundle in MeetingSignalProbe.liveRoomState(bundle: bundle) },
            readDefaultOutputRunning: { MeetingSignalProbe.defaultOutputIsRunning() }
        )
    }

    private static let assertionKeywords = [
        "webrtc", "peerconnection", "call in progress", "on a call",
        "zoom", "meeting", "facetime", "teams", "webex"
    ]

    private static func liveAssertionNames(bundle: String?) -> [String] {
        var rootPaths: [String] = []
        if let bundle {
            rootPaths = NSRunningApplication.runningApplications(withBundleIdentifier: bundle)
                .compactMap { $0.bundleURL?.path }
        }
        var unmanaged: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&unmanaged) == kIOReturnSuccess,
              let dictionary = unmanaged?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else {
            return []
        }
        var names: [String] = []
        for (pidNumber, assertions) in dictionary {
            let pid = pidNumber.int32Value
            if !rootPaths.isEmpty {
                var path = [CChar](repeating: 0, count: 4096)
                let length = proc_pidpath(pid, &path, UInt32(path.count))
                let executable = length > 0 ? String(cString: path) : ""
                guard rootPaths.contains(where: { root in
                    NSRunningApplication(processIdentifier: pid) != nil && executable.hasPrefix(root + "/Contents/")
                }) else { continue }
            }
            for assertion in assertions {
                guard let level = (assertion["AssertLevel"] as? NSNumber)?.intValue,
                      level == kIOPMAssertionLevelOn,
                      let name = assertion["AssertName"] as? String else { continue }
                let lowered = name.lowercased()
                if assertionKeywords.contains(where: { lowered.contains($0) }) {
                    names.append(name)
                }
            }
        }
        return names
    }

    private static func liveRoomState(bundle: String?) -> String {
        var sawMeeting = false
        var sawOther = false
        let browserBundles = Set(MeetingCandidateResolver.browserApps.keys)
        for app in NSWorkspace.shared.runningApplications {
            guard let appBundle = app.bundleIdentifier else { continue }
            let rootBundle: String
            if browserBundles.contains(appBundle) {
                rootBundle = appBundle
            } else if let helperRoot = browserBundles.first(where: { appBundle.lowercased().hasPrefix("\($0.lowercased()).") }) {
                rootBundle = helperRoot
            } else {
                continue
            }
            let axApp = AXUIElementCreateApplication(app.processIdentifier)
            var windowsRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windowsRef) == .success,
                  let windows = windowsRef as? [AXUIElement] else { continue }
            for window in windows {
                var documentRef: CFTypeRef?
                guard AXUIElementCopyAttributeValue(window, kAXDocumentAttribute as CFString, &documentRef) == .success,
                      let rawURL = documentRef as? String,
                      let normalized = MeetingURLNormalizer.normalize(rawURL) else { continue }
                if normalized.id.hasPrefix("slack:") || normalized.url.contains("meet.google.com") || normalized.url.contains("zoom") || normalized.url.contains("teams") || normalized.url.contains("webex") {
                    sawMeeting = true
                    if let bundle {
                        if MeetingAutoStopPolicy.bundleIDsReferToSameApp(rootBundle, bundle) { return "match" }
                        sawOther = true
                    } else {
                        return "match"
                    }
                }
            }
        }
        if let bundle, sawMeeting { return sawOther ? "other" : "none" }
        return sawMeeting ? "match" : "none"
    }

    private static func defaultOutputIsRunning() -> Bool? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &dataSize, &deviceID
        ) == noErr, deviceID != AudioDeviceID(kAudioObjectUnknown) else { return nil }
        var runningAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var running = UInt32(0)
        var runningSize = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(deviceID, &runningAddress, 0, nil, &runningSize, &running) == noErr else {
            return nil
        }
        return running != 0
    }
}

// MARK: - 5. CALL SIGNAL LOG STATE
/// Emits one call_signal line every two seconds while a recording runs so the
/// diagnostics command can follow both stream buckets from the detection log.
struct MeetingCallSignalLogState {
    var interval: TimeInterval = 2
    private var lastLoggedAt: Date?

    mutating func reset() {
        lastLoggedAt = nil
    }

    mutating func lineIfDue(
        now: Date,
        isRecording: Bool,
        micActive: Bool,
        systemActive: Bool
    ) -> String? {
        guard isRecording else {
            lastLoggedAt = nil
            return nil
        }
        if let lastLoggedAt, now.timeIntervalSince(lastLoggedAt) < interval { return nil }
        lastLoggedAt = now
        let mic = micActive ? "active" : "silent"
        let system = systemActive ? "active" : "silent"
        return "call_signal mic=\(mic) system=\(system)"
    }
}
