// ───────────────────────────────────────────────────────────────
// MODULE: Speaker Cross Process Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
@testable import TranscriberCLI
@testable import TranscriberCore
@testable import TranscriberApp

private final class SpeakerCrossProcessTestBundle: NSObject {}

/// A command-line write happens in another process than the open app. These tests prove the two
/// things that make it safe: the app learns of the change, and the write waits out a busy store.
@Suite("Speaker cross process", .serialized)
struct SpeakerCrossProcessTests {
    private final class Counter: @unchecked Sendable {
        private let lock = NSLock()
        private var value = 0

        func bump() {
            lock.lock()
            value += 1
            lock.unlock()
        }

        var count: Int { lock.lock(); defer { lock.unlock() }; return value }
    }

    private final class Handle2: @unchecked Sendable {
        private let lock = NSLock()
        private var stored = false
        var value: Bool {
            get { lock.lock(); defer { lock.unlock() }; return stored }
            set { lock.lock(); stored = newValue; lock.unlock() }
        }
    }

    private final class Handle: @unchecked Sendable {
        private let lock = NSLock()
        private var db: OpaquePointer?
        private var released: TimeInterval?

        func open(_ path: String) -> Bool { sqlite3_open(path, &db) == SQLITE_OK }
        func begin() -> Bool { sqlite3_exec(db, "BEGIN IMMEDIATE", nil, nil, nil) == SQLITE_OK }
        /// Commits and closes once, whichever of the timer or the test body gets there first.
        func finish() {
            lock.lock(); defer { lock.unlock() }
            guard db != nil else { return }
            // Taken before the commit, since another connection can write as soon as the commit lets
            // the lock go, possibly before this thread runs again: no write can finish before it.
            let committing = ProcessInfo.processInfo.systemUptime
            if sqlite3_exec(db, "COMMIT", nil, nil, nil) == SQLITE_OK { released = committing }
            sqlite3_close(db)
            db = nil
        }

        /// The uptime at which a successful commit began to let the lock go, nil until one did.
        var releasedAt: TimeInterval? { lock.lock(); defer { lock.unlock() }; return released }
    }

    /// Runs the built `transcriber-cli` as a process of its own, as an agent does, and returns once it has
    /// exited. The child never sees the store variables of the environment and is always given a
    /// temporary store, so nothing reaches the operator's library. Its output goes to files rather than
    /// pipes, and its end is awaited through the termination handler, so no thread is blocked.
    private func runCLI(_ arguments: [String], dbPath: String, supportDir: URL) async throws -> (code: Int32, stdout: String, stderr: String) {
        let directory = Bundle(for: SpeakerCrossProcessTestBundle.self).bundleURL.deletingLastPathComponent()
        let binary = directory.appendingPathComponent("transcriber-cli")
        try #require(FileManager.default.isExecutableFile(atPath: binary.path))
        let outURL = supportDir.appendingPathComponent("cli-stdout.txt")
        let errURL = supportDir.appendingPathComponent("cli-stderr.txt")
        FileManager.default.createFile(atPath: outURL.path, contents: nil)
        FileManager.default.createFile(atPath: errURL.path, contents: nil)
        let output = try FileHandle(forWritingTo: outURL)
        let errors = try FileHandle(forWritingTo: errURL)
        defer { try? output.close(); try? errors.close() }

        let process = Process()
        process.executableURL = binary
        process.arguments = ["speakers"] + arguments + ["--db-path", dbPath, "--support-dir", supportDir.path]
        var env = ProcessInfo.processInfo.environment
        env.removeValue(forKey: "TRANSCRIBER_DB_PATH"); env.removeValue(forKey: "TRANSCRIBER_SUPPORT_DIR")
        process.environment = env
        process.standardOutput = output
        process.standardError = errors
        let code: Int32 = try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do { try process.run() } catch { continuation.resume(throwing: error) }
        }
        return (code, try String(contentsOf: outURL, encoding: .utf8), try String(contentsOf: errURL, encoding: .utf8))
    }

    @MainActor
    @Test("a change noticed from another process reaches the views of this one")
    func relayCarriesTheNoticeIntoTheApp() throws {
        let local = NotificationCenter()
        let seen = Counter()
        let token = local.addObserver(forName: SpeakerNameChanges.didChange, object: nil, queue: nil) { _ in seen.bump() }
        defer { local.removeObserver(token) }
        let distributed = CapturingDistributedCenter()
        let relay = SpeakerNameChangeRelay(distributed: distributed, local: local)
        defer { relay.stop() }

        distributed.post(SpeakerNameChanges.crossProcessDidChange)

        #expect(seen.count == 1)
    }

    /// A distributed center that keeps the observers added to it instead of registering them with the
    /// session's notification server, so a test can hand a relay the notice without a post on the bus
    /// every process of the session shares.
    private final class CapturingDistributedCenter: DistributedNotificationCenter, @unchecked Sendable {
        private final class Token: NSObject {}

        private var entries: [(token: Token, name: NSNotification.Name?, block: @Sendable (Notification) -> Void)] = []

        var observers: [(name: NSNotification.Name?, block: @Sendable (Notification) -> Void)] {
            entries.map { ($0.name, $0.block) }
        }

        override func addObserver(
            forName name: NSNotification.Name?,
            object obj: Any?,
            queue: OperationQueue?,
            using block: @escaping @Sendable (Notification) -> Void
        ) -> any NSObjectProtocol {
            let token = Token()
            entries.append((token, name, block))
            return token
        }

        override func removeObserver(_ observer: Any) {
            guard let token = observer as? Token else { return }
            entries.removeAll { $0.token === token }
        }

        /// Hands a notice to the observers registered for its name without the session bus.
        func post(_ name: NSNotification.Name) {
            for entry in entries where entry.name == nil || entry.name == name {
                entry.block(Notification(name: name))
            }
        }
    }

    @MainActor
    @Test("a relay built without a local center passes the notice on to the default center the app's views listen on")
    func relayDefaultsToTheDefaultCenter() throws {
        let distributed = CapturingDistributedCenter()
        let relay = SpeakerNameChangeRelay(distributed: distributed)
        defer { relay.stop() }
        let observer = try #require(distributed.observers.first)
        #expect(distributed.observers.count == 1)
        #expect(observer.name == SpeakerNameChanges.crossProcessDidChange)

        let delivering = Handle2()
        let seen = Counter()
        // A store write in another suite posts the same name on the default center from its own thread.
        // An observer without a queue runs on the posting thread, so only a post made on this thread
        // while the relay's observer runs is counted.
        let token = NotificationCenter.default.addObserver(forName: SpeakerNameChanges.didChange, object: nil, queue: nil) { _ in
            if Thread.isMainThread && delivering.value { seen.bump() }
        }
        defer { NotificationCenter.default.removeObserver(token) }

        delivering.value = true
        observer.block(Notification(name: SpeakerNameChanges.crossProcessDidChange))
        delivering.value = false

        #expect(seen.count == 1)
    }

    @MainActor
    @Test("a stopped relay passes nothing on while a running one still does")
    func stoppedRelayIsSilent() throws {
        let stoppedLocal = NotificationCenter()
        let liveLocal = NotificationCenter()
        let stoppedSeen = Counter()
        let liveSeen = Counter()
        let stoppedToken = stoppedLocal.addObserver(forName: SpeakerNameChanges.didChange, object: nil, queue: nil) { _ in stoppedSeen.bump() }
        let liveToken = liveLocal.addObserver(forName: SpeakerNameChanges.didChange, object: nil, queue: nil) { _ in liveSeen.bump() }
        defer { stoppedLocal.removeObserver(stoppedToken); liveLocal.removeObserver(liveToken) }
        let stoppedCenter = CapturingDistributedCenter()
        let liveCenter = CapturingDistributedCenter()
        let stopped = SpeakerNameChangeRelay(distributed: stoppedCenter, local: stoppedLocal)
        let live = SpeakerNameChangeRelay(distributed: liveCenter, local: liveLocal)
        defer { live.stop() }
        stopped.stop()

        stoppedCenter.post(SpeakerNameChanges.crossProcessDidChange)
        liveCenter.post(SpeakerNameChanges.crossProcessDidChange)

        #expect(liveSeen.count == 1)
        #expect(stoppedSeen.count == 0)
    }

    @MainActor
    @Test("a relay that is dropped without a stop stops listening")
    func droppedRelayStopsListening() throws {
        let local = NotificationCenter()
        let seen = Counter()
        let token = local.addObserver(forName: SpeakerNameChanges.didChange, object: nil, queue: nil) { _ in seen.bump() }
        defer { local.removeObserver(token) }
        let droppedCenter = CapturingDistributedCenter()
        let controlCenter = CapturingDistributedCenter()
        var dropped: SpeakerNameChangeRelay? = SpeakerNameChangeRelay(distributed: droppedCenter, local: local)
        let control = SpeakerNameChangeRelay(distributed: controlCenter, local: local)
        defer { control.stop() }
        dropped = nil

        droppedCenter.post(SpeakerNameChanges.crossProcessDidChange)
        controlCenter.post(SpeakerNameChanges.crossProcessDidChange)

        #expect(seen.count == 1)
        _ = dropped
    }

    @Test("the speaker model is never fetched unless the caller allowed it")
    func diarizerRefusesWithoutConsent() async throws {
        let diarize = NativeRecordingDiarizer.makeDiarize(allowDownload: false, cacheComplete: { false })
        await #expect(throws: NativeRecordingDiarizerError.modelNotCached) {
            _ = try await diarize(URL(fileURLWithPath: "/tmp/synthetic-recording.m4a"))
        }
    }

    @Test("a write waits for a store another connection holds and then lands")
    func writeWaitsOutABusyStore() async throws {
        let fixture = try SpeakerCLIFixture()
        let meetingID = try fixture.meeting()
        let ada = try fixture.person(in: meetingID, identifier: "contact:ada", name: "Ada Synthetic")
        try fixture.voiceprint(meetingID: meetingID, label: "Speaker 1", embedding: fixture.basis(0))
        let context = CLIContext(dbPath: fixture.url.path, supportDir: fixture.url.deletingLastPathComponent().path)

        let holder = Handle()
        #expect(holder.open(fixture.url.path))
        #expect(holder.begin())
        defer { holder.finish() }
        DispatchQueue.global().asyncAfter(deadline: .now() + 1.2) { holder.finish() }

        let started = ProcessInfo.processInfo.systemUptime
        let notified = Counter()
        let visibleAtNotice = Handle2()
        let payload = try SpeakerCLI.write(
            context: context,
            action: .assign,
            meetingID: meetingID,
            label: "Speaker 1",
            person: ada,
            route: nil,
            dryRun: false,
            notify: {
                notified.bump()
                // The running app reads through its own connection when the notice arrives.
                visibleAtNotice.value = ((try? fixture.store.speakerAssignments(meetingID: meetingID)) ?? []).contains { $0.personID == ada && $0.state == .applied }
            }
        )
        let finished = ProcessInfo.processInfo.systemUptime
        #expect(visibleAtNotice.value)

        // Order, not a duration: the holder let the lock go only after the write had begun, and the
        // write finished only after that, so it waited out the holder however the scheduler stalled.
        let released = try #require(holder.releasedAt)
        #expect(released >= started)
        #expect(finished >= released)
        #expect(payload.changed)
        #expect(payload.after.personID == ada)
        #expect(notified.count == 1)
        let stored = try fixture.store.speakerAssignments(meetingID: meetingID)
        #expect(stored.contains { $0.speakerLabel == "Speaker 1" && $0.personID == ada && $0.state == .applied })
    }

    /// The distributed bus is shared by every process and suite, so only an opt-in run checks that
    /// the built command line's notice reaches another process. The gate uses the capturing center.
    @MainActor
    @Test(
        "a write by a command-line process that then exits reaches this process",
        .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_LIVE_IPC"] == "1")
    )
    func childProcessWriteAnnouncesTheChange() async throws {
        let fixture = try SpeakerCLIFixture()
        let meetingID = try fixture.meeting()
        let ada = try fixture.person(in: meetingID, identifier: "contact:ada", name: "Ada Synthetic")
        try fixture.voiceprint(meetingID: meetingID, label: "Speaker 1", embedding: fixture.basis(0))
        let support = FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-speaker-xproc-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }

        let seen = Counter()
        let token = DistributedNotificationCenter.default().addObserver(
            forName: SpeakerNameChanges.crossProcessDidChange, object: nil, queue: nil
        ) { _ in seen.bump() }
        defer { DistributedNotificationCenter.default().removeObserver(token) }
        // A notice sent before the server finished registering an observer is lost, so a probe post
        // from this process confirms the observer is live before the child runs.
        var ready = false
        let readyDeadline = ContinuousClock.now + .seconds(5)
        while !ready, ContinuousClock.now < readyDeadline {
            SpeakerNameChanges.postAcrossProcesses()
            try await Task.sleep(for: .milliseconds(100))
            ready = seen.count > 0
        }
        #expect(ready)
        let baseline = seen.count

        // The child writes, posts and exits. A notice it only queued, for a run loop that an exiting
        // command never turns, would be lost here though an in-process run would still deliver it.
        let result = try await runCLI(["assign", "\(meetingID)", "--label", "Speaker 1", "--person", ada], dbPath: fixture.url.path, supportDir: support)
        #expect(result.code == 0, "stdout \(result.stdout), stderr \(result.stderr)")
        #expect(try fixture.store.speakerAssignments(meetingID: meetingID).contains {
            $0.speakerLabel == "Speaker 1" && $0.personID == ada && $0.state == .applied
        })
        let deadline = ContinuousClock.now + .seconds(10)
        while seen.count <= baseline, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(seen.count > baseline)
    }

    // The distributed bus is shared by every process of the session and every suite of this test run,
    // and the notice carries nothing that names its sender, so a count read off the bus can be raised
    // at any moment by a post from elsewhere: no window on it can prove "exactly once" or "never". The
    // exact counts are therefore read from the notify closure the write path is handed, which nothing
    // but this call can run. The test above proves the command hands it a post that reaches another
    // process.
    @Test("a write tells the running app once, and a dry run tells it nothing")
    func writeAnnouncesTheChangeOnce() throws {
        let fixture = try SpeakerCLIFixture()
        let meetingID = try fixture.meeting()
        let ada = try fixture.person(in: meetingID, identifier: "contact:ada", name: "Ada Synthetic")
        try fixture.voiceprint(meetingID: meetingID, label: "Speaker 1", embedding: fixture.basis(0))
        let context = CLIContext(dbPath: fixture.url.path, supportDir: fixture.url.deletingLastPathComponent().path)
        var dryContext = context
        // The command opens a dry run's store read-only, so the test does too.
        dryContext.readOnly = true

        let dry = Counter()
        let predicted = try SpeakerCLI.write(
            context: dryContext, action: .assign, meetingID: meetingID, label: "Speaker 1", person: ada,
            route: nil, dryRun: true, notify: { dry.bump() }
        )
        #expect(dry.count == 0)
        #expect(predicted.dryRun)
        #expect(predicted.after.personID == ada)
        #expect(try fixture.store.speakerAssignments(meetingID: meetingID).isEmpty)

        let written = Counter()
        let payload = try SpeakerCLI.write(
            context: context, action: .assign, meetingID: meetingID, label: "Speaker 1", person: ada,
            route: nil, dryRun: false, notify: { written.bump() }
        )
        #expect(written.count == 1)
        #expect(payload.changed)
        #expect(try fixture.store.speakerAssignments(meetingID: meetingID).contains { $0.personID == ada && $0.state == .applied })
    }
}
