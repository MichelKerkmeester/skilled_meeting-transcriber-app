// ───────────────────────────────────────────────────────────────
// MODULE: Audio Process Attribution Collector Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CoreAudio
import Darwin
import Foundation
import Testing
@testable import TranscriberApp

@Suite("AudioProcessAttributionCollector")
struct AudioProcessAttributionCollectorTests {
    private func tracked(
        objectID: AudioObjectID = 77,
        pid: pid_t = 4242,
        input: Bool = true,
        output: Bool = true
    ) -> AudioProcessActivity {
        AudioProcessActivity(
            audioObjectID: objectID,
            pid: pid,
            bundleID: "com.tinyspeck.slackmacgap",
            appName: "Slack",
            isRunningInput: input,
            isRunningOutput: output,
            deviceIDs: []
        )
    }

    @Test("a failed input read drops the tracked entry instead of reading released")
    func failedInputReadDropsTrackedEntry() {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { selector, _ in
                selector == kAudioProcessPropertyIsRunningInput ? nil : true
            },
            pidPropertyOverride: { _ in 4242 }
        )
        let refreshed = collector.refreshTrackedProcesses([tracked()])
        #expect(refreshed.isEmpty)
    }

    @Test("a valid false input read keeps the entry as released state")
    func validFalseInputReadKeepsEntry() {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { selector, _ in
                selector == kAudioProcessPropertyIsRunningInput ? false : true
            },
            pidPropertyOverride: { _ in 4242 }
        )
        let refreshed = collector.refreshTrackedProcesses([tracked()])
        #expect(refreshed.count == 1)
        #expect(refreshed.first?.isRunningInput == false)
    }

    @Test("a failed output read preserves the previous output state")
    func failedOutputReadPreservesPreviousState() {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { selector, _ in
                selector == kAudioProcessPropertyIsRunningOutput ? nil : true
            },
            pidPropertyOverride: { _ in 4242 }
        )
        let refreshed = collector.refreshTrackedProcesses([tracked(output: true)])
        #expect(refreshed.count == 1)
        #expect(refreshed.first?.isRunningOutput == true)
    }

    @Test("a pid mismatch drops the tracked entry")
    func pidMismatchDropsTrackedEntry() {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { _, _ in true },
            pidPropertyOverride: { _ in 9999 }
        )
        let refreshed = collector.refreshTrackedProcesses([tracked()])
        #expect(refreshed.isEmpty)
    }

    @Test("the pid scoped enumeration keeps a client whose input stopped")
    func pidScopedEnumerationKeepsIdleClient() {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { selector, _ in
                selector == kAudioProcessPropertyIsRunningInput ? false : true
            },
            pidPropertyOverride: { _ in 4242 },
            processObjectIDsOverride: { [77, 78] }
        )
        let activities = collector.processActivities(pids: [4242])
        #expect(activities.count == 2)
        #expect(activities.allSatisfy { $0.pid == 4242 && !$0.isRunningInput })
    }

    @Test("the pid scoped enumeration skips other pids and unread input flags")
    func pidScopedEnumerationSkipsOtherPidsAndUnreadFlags() {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { selector, objectID in
                if selector == kAudioProcessPropertyIsRunningInput, objectID == 78 { return nil }
                return true
            },
            pidPropertyOverride: { objectID in objectID == 79 ? 9999 : 4242 },
            processObjectIDsOverride: { [77, 78, 79] }
        )
        let activities = collector.processActivities(pids: [4242])
        #expect(activities.count == 1)
        #expect(activities.first?.audioObjectID == 77)
        #expect(activities.first?.isRunningInput == true)
    }

    @Test("the discovery list still excludes clients whose input stopped")
    func discoveryListExcludesIdleClients() {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { selector, _ in
                selector == kAudioProcessPropertyIsRunningInput ? false : true
            },
            pidPropertyOverride: { _ in 4242 },
            processObjectIDsOverride: { [77] }
        )
        #expect(collector.activeInputProcesses().isEmpty)
    }

    @Test("the process start time read succeeds for a live pid")
    func processStartTimeReadSucceedsForLivePID() {
        #expect(ProcessIdentity.processStartTime(forPID: getpid()) != nil)
        // A pid above the macOS pid maximum cannot exist, so the read fails.
        #expect(ProcessIdentity.processStartTime(forPID: 99_999_999) == nil)
    }

    @Test("the default liveness probe tells a reused pid apart through the start time")
    func defaultLivenessTellsReusedPIDApart() {
        let pid = getpid()
        let real = ProcessIdentity.processStartTime(forPID: pid)
        #expect(real != nil)
        #expect(ProcessIdentity(pid: pid, startTime: real).isRunning)
        // An unreadable remembered start time falls back to the pid check,
        // which reads alive, the safe direction.
        #expect(ProcessIdentity(pid: pid, startTime: nil).isRunning)
        // A start time that does not match belongs to a process that already
        // quit and left its pid to this one.
        #expect(!ProcessIdentity(pid: pid, startTime: (real ?? 0) - 60).isRunning)
        #expect(!ProcessIdentity(pid: pid, startTime: (real ?? 0) + 60).isRunning)
    }

    /// Starts one short-lived child process and returns its pid with the start
    /// time read while it ran.
    private func startChild() throws -> (process: Process, pid: pid_t, startTime: TimeInterval) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sleep")
        process.arguments = ["30"]
        try process.run()
        let pid = process.processIdentifier
        return (process, pid, try #require(ProcessIdentity.processStartTime(forPID: pid)))
    }

    @Test("a reaped pid reads as gone with and without a remembered start time")
    func reapedPIDReadsGone() throws {
        let child = try startChild()
        #expect(ProcessIdentity(pid: child.pid, startTime: child.startTime).isRunning)
        #expect(ProcessIdentity(pid: child.pid, startTime: nil).isRunning)
        child.process.terminate()
        child.process.waitUntilExit()
        #expect(!ProcessIdentity(pid: child.pid, startTime: child.startTime).isRunning)
        #expect(!ProcessIdentity(pid: child.pid, startTime: nil).isRunning)
    }

    @Test("a process that quit but was not reaped yet reads as gone")
    func unreapedPIDReadsGone() throws {
        var pid = pid_t(0)
        let argument = strdup("true")
        defer { free(argument) }
        var arguments: [UnsafeMutablePointer<CChar>?] = [argument, nil]
        try #require(posix_spawn(&pid, "/usr/bin/true", nil, nil, &arguments, nil) == 0)
        defer { waitpid(pid, nil, 0) }
        // Wait for the exit without collecting it, so the pid stays taken.
        var info = siginfo_t()
        try #require(waitid(P_PID, id_t(pid), &info, WEXITED | WNOWAIT) == 0)
        try #require(kill(pid, 0) == 0)
        #expect(!ProcessIdentity(pid: pid, startTime: 1_800_000_000).isRunning)
        #expect(!ProcessIdentity(pid: pid, startTime: nil).isRunning)
    }

    @Test("a pid that another user's process took over reads as gone")
    func foreignProcessBehindRememberedPIDReadsGone() throws {
        // The launchd process belongs to root, so its start time cannot be read here,
        // which is what a reused pid looks like when a system process takes it.
        try #require(getuid() != 0)
        try #require(ProcessIdentity.readStartTime(forPID: 1) == .notPermitted)
        #expect(!ProcessIdentity(pid: 1, startTime: 1_800_000_000, bundleID: "com.tinyspeck.slackmacgap").isRunning)
        // A process whose start time was never readable stays unverifiable.
        #expect(ProcessIdentity(pid: 1, startTime: nil).isRunning)
    }

    @Test("an unverifiable identity reads gone only when another app holds the pid")
    func unverifiableIdentityFallsBackToBundle() {
        let slack = "com.tinyspeck.slackmacgap"
        let known = ProcessIdentity(pid: 4242, startTime: 1000, bundleID: slack)
        let unread = ProcessIdentity(pid: 4242, startTime: nil, bundleID: slack)
        let pairs: [(ProcessIdentity, ProcessIdentity.StartTimeRead)] = [
            (known, .failed), (unread, .failed), (unread, .known(2000)), (unread, .notPermitted)
        ]
        for (identity, read) in pairs {
            #expect(!identity.matchesCurrentProcess(startTime: read, bundleID: "com.google.Chrome"))
            #expect(identity.matchesCurrentProcess(startTime: read, bundleID: slack))
            #expect(identity.matchesCurrentProcess(startTime: read, bundleID: "\(slack).helper"))
            #expect(identity.matchesCurrentProcess(startTime: read, bundleID: nil))
        }
        // A placeholder bundle id names no app, so it disproves nothing.
        let unnamed = ProcessIdentity(
            pid: 4242, startTime: nil, bundleID: "\(ProcessIdentity.unresolvedBundlePrefix)4242"
        )
        #expect(unnamed.matchesCurrentProcess(startTime: .known(2000), bundleID: slack))
        // Two known start times decide alone.
        #expect(known.matchesCurrentProcess(startTime: .known(1000.0005), bundleID: nil))
        #expect(!known.matchesCurrentProcess(startTime: .known(2000), bundleID: slack))
    }

    @Test("a tracked refresh fills in a start time that could not be read before")
    func refreshFillsMissingStartTime() throws {
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { _, _ in true },
            pidPropertyOverride: { _ in getpid() }
        )
        let unread = AudioProcessActivity(
            audioObjectID: 77, pid: getpid(), bundleID: "com.tinyspeck.slackmacgap", appName: "Slack",
            isRunningInput: true, isRunningOutput: true, deviceIDs: []
        )
        let refreshed = try #require(collector.refreshTrackedProcesses([unread]).first)
        #expect(refreshed.processStartTime == ProcessIdentity.processStartTime(forPID: getpid()))
        #expect(refreshed.processStartTime != nil)
    }

    @Test("start times compare as same, different, or unverifiable")
    func startTimeComparison() {
        #expect(ProcessIdentity.compareStartTimes(nil, nil) == .unverifiable)
        #expect(ProcessIdentity.compareStartTimes(nil, 1000) == .unverifiable)
        #expect(ProcessIdentity.compareStartTimes(1000, nil) == .unverifiable)
        #expect(ProcessIdentity.compareStartTimes(1000, 1000) == .same)
        #expect(ProcessIdentity.compareStartTimes(1000, 1000 + 0.0005) == .same)
        #expect(ProcessIdentity.compareStartTimes(1000, 1001) == .different)
    }

    @Test("the default collector drops a tracked object whose properties cannot be read")
    func defaultCollectorDropsUnreadableObject() {
        let collector = AudioProcessAttributionCollector()
        let bogus = tracked(objectID: 0x7FFFFF01, pid: getpid())
        #expect(collector.refreshTrackedProcesses([bogus]).isEmpty)
    }

    @Test("the pid scoped enumeration resolves one synthetic object for a live pid")
    func pidScopedEnumerationResolvesSyntheticObject() {
        // The override seams feed one synthetic object for this process through
        // the real property path, so the pid filter and the start-time recording
        // are proven instead of looping over a host-dependent list that can be
        // empty and pass vacuously.
        let collector = AudioProcessAttributionCollector(
            boolPropertyOverride: { _, _ in true },
            pidPropertyOverride: { _ in getpid() },
            processObjectIDsOverride: { [77] }
        )
        let activities = collector.processActivities(pids: [getpid()])
        #expect(activities.count == 1)
        #expect(activities.first?.pid == getpid())
        #expect(activities.first?.isRunningInput == true)
        #expect(activities.first?.processStartTime != nil)
        // A pid filter that matches nothing returns nothing.
        #expect(collector.processActivities(pids: [getpid() + 1]).isEmpty)
    }

    /// The pids CoreAudio lists on this host, read here without the collector.
    private static func hostAudioPIDs() -> Set<pid_t> {
        func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
            AudioObjectPropertyAddress(
                mSelector: selector,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
        }
        let system = AudioObjectID(kAudioObjectSystemObject)
        var listAddress = address(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &listAddress, 0, nil, &size) == noErr, size > 0 else { return [] }
        var objects = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &listAddress, 0, nil, &size, &objects) == noErr else { return [] }
        return Set(objects.compactMap { object in
            var pidAddress = address(kAudioProcessPropertyPID)
            var pid = pid_t(0)
            var pidSize = UInt32(MemoryLayout<pid_t>.size)
            guard AudioObjectGetPropertyData(object, &pidAddress, 0, nil, &pidSize, &pid) == noErr, pid > 0 else {
                return nil
            }
            return pid
        })
    }

    @Test(
        "the default collector enumerates every audio process the host lists",
        .enabled(if: !AudioProcessAttributionCollectorTests.hostAudioPIDs().isEmpty, "the host lists no audio process")
    )
    func defaultCollectorEnumeratesHost() {
        let before = Self.hostAudioPIDs()
        let found = Set(AudioProcessAttributionCollector().processActivities(pids: before).map(\.pid))
        // A process can start or quit between the reads, so only the ones the
        // host listed on both sides of the enumeration must be there.
        let stable = before.intersection(Self.hostAudioPIDs())
        #expect(!stable.isEmpty)
        #expect(stable.isSubset(of: found))
    }
}
