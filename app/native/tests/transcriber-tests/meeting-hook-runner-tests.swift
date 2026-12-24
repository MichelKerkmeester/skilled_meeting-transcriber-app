// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Hook Runner Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Darwin
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("MeetingHookRunner")
struct MeetingHookRunnerTests {

    @Test("disabled hook is a no-op")
    func disabledHookIsNoOp() async throws {
        let directory = makeTemporaryDirectory()
        let runner = MeetingHookRunner(supportDirectory: directory)
        let event = makeEvent(id: 101)

        await Task.detached {
            runner.executeIfConfigured(event: event, config: AppConfig())
        }.value

        #expect(FileManager.default.fileExists(atPath: runner.logURL.path) == false)
    }

    @Test("empty path logs a skipped entry")
    func emptyPathLogsSkippedEntry() async throws {
        let directory = makeTemporaryDirectory()
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 102), config: config)
        }.value

        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("skipped: hook enabled but no executable path configured"))
    }

    @Test("the skill's filing script is found at its new place, and no other script is guessed")
    func followsTheMovedScript() async throws {
        let root = makeTemporaryDirectory().appendingPathComponent("repository", isDirectory: true)
        let moved = root.appendingPathComponent("sk-cli--skilled-transcriber/scripts", isDirectory: true)
        let output = root.appendingPathComponent("ran.txt")
        let old = root.appendingPathComponent("scripts/file_new_meeting.py").path
        try FileManager.default.createDirectory(at: moved, withIntermediateDirectories: true)
        #expect(MovedSkillPaths.hookScript(old) == old)
        for name in ["file_new_meeting.py", "mine.py"] {
            _ = try makeScript(directory: moved, name: name, body: "#!/bin/sh\ncat > /dev/null\necho \"$0 $*\" > \"\(output.path)\"\n")
        }
        let runner = MeetingHookRunner(supportDirectory: makeTemporaryDirectory())
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = old
        config.meetingHookTimeoutSeconds = 60
        let settings = config
        #expect(await Task.detached { runner.executeIfConfigured(event: makeEvent(id: 7), config: settings) }.value == nil)
        #expect(try String(contentsOf: output, encoding: .utf8) == moved.path + "/file_new_meeting.py \n")

        // The same file name elsewhere, or another script of the person's, is never replaced.
        for path in [root.path + "/scripts/mine.py", root.path + "/tools/file_new_meeting.py"] {
            #expect(MovedSkillPaths.hookScript(path) == path)
        }
        // A script that still exists at the old place is used as it is.
        try FileManager.default.createDirectory(at: root.appendingPathComponent("scripts"), withIntermediateDirectories: true)
        _ = try makeScript(directory: root.appendingPathComponent("scripts"), name: "file_new_meeting.py", body: "#!/bin/sh\n")
        #expect(MovedSkillPaths.hookScript(old) == old)
    }

    @Test("a filing script from before the move gets the library the meeting is in")
    func earlierScriptGetsTheCurrentLibrary() async throws {
        let root = makeTemporaryDirectory(), support = makeTemporaryDirectory()
        let scripts = root.appendingPathComponent("scripts", isDirectory: true)
        try FileManager.default.createDirectory(at: scripts, withIntermediateDirectories: true)
        let output = root.appendingPathComponent("ran.txt")
        func run(_ name: String, _ note: String) async throws -> String {
            let script = try makeScript(directory: scripts, name: name, body: "#!/bin/sh\n# \(note)\ncat > /dev/null\necho \"$*\" > \"\(output.path)\"\n")
            var config = AppConfig()
            config.meetingHookEnabled = true
            config.meetingHookPath = script.path
            config.meetingHookTimeoutSeconds = 60
            let settings = config
            let runner = MeetingHookRunner(supportDirectory: support)
            _ = await Task.detached { runner.executeIfConfigured(event: makeEvent(id: 8), config: settings) }.value
            return try String(contentsOf: output, encoding: .utf8).trimmingCharacters(in: .newlines)
        }
        let earlier = "\"Library/Application Support/\(LegacyIdentityTable.supportDirectoryName)\""
        #expect(try await run("file_new_meeting.py", earlier) == "--db \(support.path)/transcriber.db")
        #expect(try await run("file_new_meeting.py", "current") == "")
        #expect(try await run("mine.sh", earlier) == "")
    }

    @Test("a hook that cannot run or fails gives the person a reason, and a good run gives none")
    func problemsAreReported() async throws {
        let directory = makeTemporaryDirectory()
        let runner = MeetingHookRunner(supportDirectory: directory)
        func run(_ path: String) async -> String? {
            var config = AppConfig()
            config.meetingHookEnabled = true
            config.meetingHookPath = path
            config.meetingHookTimeoutSeconds = 60
            let settings = config
            return await Task.detached { runner.executeIfConfigured(event: makeEvent(id: 9), config: settings) }.value
        }
        #expect(await run(directory.path + "/gone.py")?.contains("no longer at") == true)
        #expect(await run(try makeScript(directory: directory, name: "bad.sh", body: "#!/bin/sh\nexit 3\n").path)?.contains("error") == true)
        #expect(await run(try makeScript(directory: directory, name: "good.sh", body: "#!/bin/sh\ncat > /dev/null\n").path) == nil)
        #expect(MeetingHookRunner.problem(enabled: false, storedPath: "/gone") == nil)
    }

    @Test("valid executable receives stdin payload")
    func validExecutableReceivesPayload() async throws {
        let directory = makeTemporaryDirectory()
        let outputURL = directory.appendingPathComponent("payload.json")
        let scriptURL = try makeScript(
            directory: directory,
            name: "capture-payload.sh",
            body: """
            #!/bin/sh
            cat > "\(outputURL.path)"
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 60

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 125), config: config)
        }.value

        let payload = try String(contentsOf: outputURL, encoding: .utf8)
        #expect(payload.contains("\"event\":\"meeting.completed\""))
        #expect(payload.contains("\"id\":125"))
    }

    @Test("timeout kills long running executable and logs timeout")
    func timeoutLogsAndTerminatesProcess() async throws {
        let directory = makeTemporaryDirectory()
        let scriptURL = try makeScript(
            directory: directory,
            name: "sleep-forever.sh",
            body: """
            #!/bin/sh
            sleep 10
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 1

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 201), config: config)
        }.value

        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("timed out: id=201"))
    }

    @Test("non-zero exit logs failure")
    func nonZeroExitLogsFailure() async throws {
        let directory = makeTemporaryDirectory()
        let scriptURL = try makeScript(
            directory: directory,
            name: "fail.sh",
            body: """
            #!/bin/sh
            echo "hook stderr" >&2
            exit 7
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 60

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 301), config: config)
        }.value

        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("failed: id=301"))
        #expect(log.contains("exit=7"))
        #expect(log.contains("stderr=hook stderr"))
    }

    @Test("non-zero exit logs the reported status")
    func nonZeroExitLogsReportedStatus() async throws {
        let directory = makeTemporaryDirectory()
        let scriptURL = try makeScript(
            directory: directory,
            name: "exit-three.sh",
            body: """
            #!/bin/sh
            exit 3
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 60

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 401), config: config)
        }.value

        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("failed: id=401"))
        #expect(log.contains("exit=3"))
    }

    @Test("signal-killed hook logs the signal")
    func signalKilledHookLogsReason() async throws {
        let directory = makeTemporaryDirectory()
        let scriptURL = try makeScript(
            directory: directory,
            name: "kill-self.sh",
            body: """
            #!/bin/sh
            kill -9 $$
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 60

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 402), config: config)
        }.value

        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("failed: id=402"))
        #expect(log.contains("signal=9"))
        #expect(log.contains("exit=") == false)
    }

    @Test("log rotates past one megabyte")
    func logRotatesPastOneMegabyte() async throws {
        let directory = makeTemporaryDirectory()
        let runner = MeetingHookRunner(supportDirectory: directory)
        try Data(repeating: 0x61, count: 1_048_577).write(to: runner.logURL)
        var config = AppConfig()
        config.meetingHookEnabled = true

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 400), config: config)
        }.value

        let rotatedURL = directory.appendingPathComponent("meeting-hook.log.1")
        #expect(FileManager.default.fileExists(atPath: rotatedURL.path))
        let rotatedData = try Data(contentsOf: rotatedURL)
        #expect(rotatedData.count == 1_048_577)

        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        let lines = log.split(separator: "\n", omittingEmptySubsequences: true)
        #expect(lines.count == 1)
        #expect(lines.first?.contains("skipped") == true)
    }

    @Test("log of exactly one megabyte is not rotated")
    func logAtExactLimitIsNotRotated() async throws {
        let directory = makeTemporaryDirectory()
        let runner = MeetingHookRunner(supportDirectory: directory)
        try Data(repeating: 0x61, count: 1_048_576).write(to: runner.logURL)
        var config = AppConfig()
        config.meetingHookEnabled = true

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 508), config: config)
        }.value

        let rotatedURL = directory.appendingPathComponent("meeting-hook.log.1")
        #expect(FileManager.default.fileExists(atPath: rotatedURL.path) == false)

        let attributes = try FileManager.default.attributesOfItem(atPath: runner.logURL.path)
        let size = (attributes[.size] as? NSNumber)?.intValue ?? 0
        #expect(size > 1_048_576)
        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("skipped: hook enabled but no executable path configured"))
    }

    @Test("payload carries meeting details")
    func payloadCarriesMeetingDetails() async throws {
        let directory = makeTemporaryDirectory()
        let outputURL = directory.appendingPathComponent("payload.json")
        let scriptURL = try makeScript(
            directory: directory,
            name: "capture-details.sh",
            body: """
            #!/bin/sh
            cat > "\(outputURL.path)"
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 60
        let event = MeetingHookEvent(
            schemaVersion: 1,
            event: "meeting.completed",
            kind: "meeting",
            id: 403,
            completedAt: "2026-04-24T12:34:56Z",
            title: "Weekly sync",
            startedAt: "2026-04-24T11:00:00Z",
            durationSeconds: 3296.5,
            source: "meeting"
        )

        await Task.detached {
            runner.executeIfConfigured(event: event, config: config)
        }.value

        let data = try Data(contentsOf: outputURL)
        let decoded = try JSONDecoder().decode(MeetingHookEvent.self, from: data)
        #expect(decoded == event)
        #expect(decoded.schemaVersion == 1)
    }

    @Test("the system log gets the outcome of a failed script and neither its path nor its output")
    func systemLogHoldsNoPathAndNoOutput() async throws {
        final class Lines: @unchecked Sendable {
            private let lock = NSLock()
            private var stored: [String] = []
            func add(_ line: String) { lock.withLock { stored.append(line) } }
            var all: [String] { lock.withLock { stored } }
        }
        let directory = makeTemporaryDirectory()
        let scriptURL = try makeScript(
            directory: directory,
            name: "tells-too-much.sh",
            body: """
            #!/bin/sh
            cat > /dev/null
            echo "could not file Velmoor planning" >&2
            exit 7
            """
        )
        let lines = Lines()
        let runner = MeetingHookRunner(supportDirectory: directory, systemLog: { lines.add($0) })
        func run(_ path: String) async {
            var config = AppConfig()
            config.meetingHookEnabled = true
            config.meetingHookPath = path
            config.meetingHookTimeoutSeconds = 60
            let settings = config
            _ = await Task.detached { runner.executeIfConfigured(event: makeEvent(id: 405), config: settings) }.value
        }
        await run(scriptURL.path)
        await run(directory.path + "/gone.sh")

        #expect(lines.all.contains { $0.contains("started: id=405 timeout=60s") })
        #expect(lines.all.contains { $0.contains("failed: id=405 exit=7") })
        #expect(lines.all.contains { $0.hasSuffix("launch failed: executable does not exist") })
        #expect(lines.all.allSatisfy { !$0.contains(directory.path) && !$0.contains("Velmoor") })
        // The file next to the library keeps the whole line.
        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("failed: id=405 path=\(scriptURL.path) exit=7 stderr=could not file Velmoor planning"))
        #expect(log.contains("launch failed: executable does not exist path=\(directory.path)/gone.sh"))
    }

    @Test("log omits the meeting title")
    func logOmitsMeetingTitle() async throws {
        let directory = makeTemporaryDirectory()
        let successScriptURL = try makeScript(
            directory: directory,
            name: "succeed.sh",
            body: """
            #!/bin/sh
            exit 0
            """
        )
        let failureScriptURL = try makeScript(
            directory: directory,
            name: "fail-loudly.sh",
            body: """
            #!/bin/sh
            echo boom >&2
            exit 1
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = successScriptURL.path
        config.meetingHookTimeoutSeconds = 60
        let event = MeetingHookEvent(
            schemaVersion: 1,
            event: "meeting.completed",
            kind: "meeting",
            id: 404,
            completedAt: "2026-04-24T12:34:56Z",
            title: "Secret plan"
        )

        await Task.detached {
            runner.executeIfConfigured(event: event, config: config)
        }.value

        config.meetingHookPath = failureScriptURL.path

        await Task.detached {
            runner.executeIfConfigured(event: event, config: config)
        }.value

        let log = try String(contentsOf: runner.logURL, encoding: .utf8)
        #expect(log.contains("Secret plan") == false)
        #expect(log.contains("completed: id=404"))
        #expect(log.contains("failed: id=404"))
    }

    @Test("a background child does not hold the outcome line back")
    func backgroundChildDoesNotBlockTheOutcomeLine() throws {
        let directory = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let childURL = directory.appendingPathComponent("child.pid")
        let scriptURL = try makeScript(
            directory: directory,
            name: "leaves-a-child.sh",
            body: """
            #!/bin/sh
            sleep 30 &
            echo $! > "\(childURL.path)"
            exit 0
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 60
        var children: [pid_t] = []
        defer { killIfRunning(children) }

        let dispatched = dispatchHook(
            runner: runner,
            event: makeEvent(id: 501),
            config: config,
            deadline: 3
        )
        children = waitForProcessIdentifiers(in: childURL, count: 1, deadline: 2)

        let log = (try? String(contentsOf: runner.logURL, encoding: .utf8)) ?? ""
        #expect(dispatched)
        #expect(log.contains("completed: id=501"))
        #expect(log.contains("exit=0"))
    }

    @Test("a timeout kills the hook and the child that ignores the signal")
    func timeoutKillsTheHookProcessGroup() throws {
        let directory = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let identifiersURL = directory.appendingPathComponent("pids.txt")
        let scriptURL = try makeScript(
            directory: directory,
            name: "stubborn-child.sh",
            body: """
            #!/bin/sh
            (trap '' TERM; sleep 30) &
            echo $$ > "\(identifiersURL.path)"
            echo $! >> "\(identifiersURL.path)"
            wait
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 1
        var identifiers: [pid_t] = []
        defer { killIfRunning(identifiers) }

        let dispatched = dispatchHook(
            runner: runner,
            event: makeEvent(id: 502),
            config: config,
            deadline: 5
        )
        identifiers = waitForProcessIdentifiers(in: identifiersURL, count: 2, deadline: 2)

        let log = (try? String(contentsOf: runner.logURL, encoding: .utf8)) ?? ""
        #expect(dispatched)
        #expect(log.contains("timed out: id=502"))
        #expect(waitForExit(of: identifiers, deadline: 2))
    }

    @Test("the kill target is the group only when the hook leads it")
    func groupKillTargetsOnlyAGroupTheHookLeads() {
        #expect(MeetingHookRunner.groupKillTarget(pid: 500, processGroup: 500) == -500)
        #expect(MeetingHookRunner.groupKillTarget(pid: 500, processGroup: 77) == 500)
        #expect(MeetingHookRunner.groupKillTarget(pid: 1, processGroup: 1) == 1)
        #expect(MeetingHookRunner.groupKillTarget(pid: 0, processGroup: 0) == 0)
    }

    @Test("stdin payload reaches a reading hook while an unread pipe does not block the caller")
    func stdinWriteDeliversPayloadWithoutBlockingTheCaller() async throws {
        let directory = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let outputURL = directory.appendingPathComponent("payload.json")
        let readingScriptURL = try makeScript(
            directory: directory,
            name: "read-stdin.sh",
            body: """
            #!/bin/sh
            cat > "\(outputURL.path)"
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var readingConfig = AppConfig()
        readingConfig.meetingHookEnabled = true
        readingConfig.meetingHookPath = readingScriptURL.path
        readingConfig.meetingHookTimeoutSeconds = 60

        await Task.detached {
            runner.executeIfConfigured(event: makeEvent(id: 506), config: readingConfig)
        }.value

        let payload = try String(contentsOf: outputURL, encoding: .utf8)
        #expect(payload.contains("\"id\":506"))

        let identifierURL = directory.appendingPathComponent("ignores-stdin.pid")
        let ignoringScriptURL = try makeScript(
            directory: directory,
            name: "ignore-stdin.sh",
            body: """
            #!/bin/sh
            echo $$ > "\(identifierURL.path)"
            exec sleep 30
            """
        )
        var ignoringConfig = AppConfig()
        ignoringConfig.meetingHookEnabled = true
        ignoringConfig.meetingHookPath = ignoringScriptURL.path
        ignoringConfig.meetingHookTimeoutSeconds = 1
        var identifiers: [pid_t] = []
        defer { killIfRunning(identifiers) }
        var event = makeEvent(id: 507)
        event.title = String(repeating: "a", count: 300_000)

        let dispatched = dispatchHook(runner: runner, event: event, config: ignoringConfig, deadline: 5)
        identifiers = waitForProcessIdentifiers(in: identifierURL, count: 1, deadline: 2)

        let log = (try? String(contentsOf: runner.logURL, encoding: .utf8)) ?? ""
        #expect(dispatched)
        #expect(log.contains("timed out: id=507"))
    }

    @Test("a hook that ignores stdin still hits the timeout")
    func hookThatNeverReadsStdinStillTimesOut() throws {
        let directory = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let identifierURL = directory.appendingPathComponent("hook.pid")
        let scriptURL = try makeScript(
            directory: directory,
            name: "ignores-stdin.sh",
            body: """
            #!/bin/sh
            echo $$ > "\(identifierURL.path)"
            exec sleep 30
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 1
        var identifiers: [pid_t] = []
        defer { killIfRunning(identifiers) }
        var event = makeEvent(id: 504)
        event.title = String(repeating: "a", count: 300_000)

        let dispatched = dispatchHook(runner: runner, event: event, config: config, deadline: 5)
        identifiers = waitForProcessIdentifiers(in: identifierURL, count: 1, deadline: 2)

        let log = (try? String(contentsOf: runner.logURL, encoding: .utf8)) ?? ""
        #expect(dispatched)
        #expect(log.contains("timed out: id=504"))
    }

    @Test("closing stdin early does not hide the exit status")
    func hookThatClosesStdinStillLogsItsExitStatus() throws {
        let directory = makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let identifierURL = directory.appendingPathComponent("hook.pid")
        let scriptURL = try makeScript(
            directory: directory,
            name: "closes-stdin.sh",
            body: """
            #!/bin/sh
            echo $$ > "\(identifierURL.path)"
            exec 0<&-
            sleep 1
            exit 3
            """
        )
        let runner = MeetingHookRunner(supportDirectory: directory)
        var config = AppConfig()
        config.meetingHookEnabled = true
        config.meetingHookPath = scriptURL.path
        config.meetingHookTimeoutSeconds = 60
        var identifiers: [pid_t] = []
        defer { killIfRunning(identifiers) }
        var event = makeEvent(id: 505)
        event.title = String(repeating: "a", count: 300_000)

        let dispatched = dispatchHook(runner: runner, event: event, config: config, deadline: 5)
        identifiers = waitForProcessIdentifiers(in: identifierURL, count: 1, deadline: 2)

        let log = (try? String(contentsOf: runner.logURL, encoding: .utf8)) ?? ""
        #expect(dispatched)
        #expect(log.contains("exit=3"))
    }

    /// Runs the dispatch off the test thread so a hook that outlives its own
    /// timeout reports a failure instead of stalling the run.
    private func dispatchHook(
        runner: MeetingHookRunner,
        event: MeetingHookEvent,
        config: AppConfig,
        deadline: TimeInterval
    ) -> Bool {
        let finished = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .userInitiated).async {
            runner.executeIfConfigured(event: event, config: config)
            finished.signal()
        }
        if finished.wait(timeout: .now() + deadline) == .success {
            return true
        }
        Issue.record("hook dispatch did not finish within \(Int(deadline)) seconds")
        return false
    }

    private func processIdentifiers(in url: URL) -> [pid_t] {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").compactMap { pid_t($0) }
    }

    private func waitForProcessIdentifiers(in url: URL, count: Int, deadline: TimeInterval) -> [pid_t] {
        let limit = Date().addingTimeInterval(deadline)
        while Date() < limit {
            let identifiers = processIdentifiers(in: url)
            if identifiers.count >= count { return identifiers }
            usleep(10_000)
        }
        let identifiers = processIdentifiers(in: url)
        if identifiers.count < count {
            Issue.record("the hook recorded \(identifiers.count) of \(count) process identifiers")
        }
        return identifiers
    }

    private func isRunning(_ identifier: pid_t) -> Bool {
        guard identifier > 1 else { return false }
        return kill(identifier, 0) == 0 || errno == EPERM
    }

    private func killIfRunning(_ identifiers: [pid_t]) {
        for identifier in identifiers where isRunning(identifier) {
            kill(identifier, SIGKILL)
        }
    }

    private func waitForExit(of identifiers: [pid_t], deadline: TimeInterval) -> Bool {
        guard !identifiers.isEmpty else { return false }
        let limit = Date().addingTimeInterval(deadline)
        while Date() < limit {
            if identifiers.allSatisfy({ !isRunning($0) }) { return true }
            usleep(10_000)
        }
        return identifiers.allSatisfy { !isRunning($0) }
    }

    private func makeEvent(id: Int64) -> MeetingHookEvent {
        MeetingHookEvent(
            schemaVersion: 1,
            event: "meeting.completed",
            kind: "meeting",
            id: id,
            completedAt: "2026-04-24T12:34:56Z"
        )
    }

    private func makeTemporaryDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-hook-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func makeScript(directory: URL, name: String, body: String) throws -> URL {
        let url = directory.appendingPathComponent(name)
        try Data(body.utf8).write(to: url)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        return url
    }
}
