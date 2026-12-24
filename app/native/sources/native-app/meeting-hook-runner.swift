// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Hook Runner
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import os

// MARK: - 2. MEETING HOOK DISPATCHING
protocol MeetingHookDispatching {
    func dispatchCompletedMeetingHook(meetingID: Int64, completedAt: Date, details: MeetingHookDetails?, config: AppConfig)
}

// MARK: - 3. MEETING HOOK EVENT
struct MeetingHookEvent: Codable, Equatable {
    let schemaVersion: Int
    let event: String
    let kind: String
    let id: Int64
    let completedAt: String
    var title: String? = nil
    var startedAt: String? = nil
    var durationSeconds: Double? = nil
    var source: String? = nil
}

// MARK: - 4. MEETING HOOK DETAILS
struct MeetingHookDetails: Equatable, Sendable {
    let title: String
    let startedAt: Date
    let durationSeconds: Double
    let source: String
}

// MARK: - 5. BOUNDED OUTPUT BUFFER
private final class BoundedOutputBuffer {
    private let capacity: Int
    private let queue = DispatchQueue(label: "com.skilled.transcriber.native.meeting-hook-output-buffer")
    private var data = Data()

    init(capacity: Int) {
        self.capacity = max(capacity, 1)
    }

    func append(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        queue.sync {
            data.append(chunk)
            if data.count > capacity {
                data.removeFirst(data.count - capacity)
            }
        }
    }

    func stringValue() -> String? {
        queue.sync {
            guard !data.isEmpty else { return nil }
            return String(decoding: data, as: UTF8.self)
        }
    }
}

// MARK: - 6. MEETING HOOK RUNNER
final class MeetingHookRunner: MeetingHookDispatching {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingHook")
    private static let maxLoggedStandardErrorBytes = 4096
    private static let stderrDrainSeconds = 1
    private static let maxLogBytes: UInt64 = 1_048_576

    private let supportDirectory: URL
    private let fileManager: FileManager
    private let logQueue = DispatchQueue(label: "com.skilled.transcriber.native.meeting-hook-log")
    private let dateProvider: () -> Date
    private let systemLog: (String) -> Void
    /// Called after each run with the problem to show, or nil after a run that went well.
    @MainActor var onFinish: ((String?) -> Void)?

    init(
        supportDirectory: URL = AppIdentity.supportDirectoryURL,
        fileManager: FileManager = .default,
        dateProvider: @escaping () -> Date = Date.init,
        systemLog: ((String) -> Void)? = nil
    ) {
        self.supportDirectory = supportDirectory
        self.fileManager = fileManager
        self.dateProvider = dateProvider
        self.systemLog = systemLog ?? { line in MeetingHookRunner.logger.log("\(line, privacy: .public)") }
    }

    var logURL: URL {
        supportDirectory.appendingPathComponent("meeting-hook.log")
    }

    func dispatchCompletedMeetingHook(meetingID: Int64, completedAt: Date, details: MeetingHookDetails?, config: AppConfig) {
        let event = MeetingHookEvent(
            schemaVersion: 1,
            event: "meeting.completed",
            kind: "meeting",
            id: meetingID,
            completedAt: Self.iso8601Formatter.string(from: completedAt),
            title: details?.title,
            startedAt: details.map { Self.iso8601Formatter.string(from: $0.startedAt) },
            durationSeconds: details?.durationSeconds,
            source: details?.source
        )

        guard config.meetingHookEnabled else { return }
        Task.detached(priority: .utility) { [self] in
            let problem = executeIfConfigured(event: event, config: config)
            await MainActor.run { onFinish?(problem) }
        }
    }

    /// Why the hook cannot start, in words for the person, or nil when it can.
    static func problem(enabled: Bool, storedPath: String, fileManager: FileManager = .default) -> (message: String, log: String, path: String?)? {
        guard enabled else { return nil }
        let stored = storedPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !stored.isEmpty else {
            return ("No script is chosen.", "skipped: hook enabled but no executable path configured", nil)
        }
        guard NSString(string: stored).isAbsolutePath else {
            return ("The path of the script is not complete.", "skipped: hook path must be absolute", stored)
        }
        let path = MovedSkillPaths.hookScript(stored, fileManager: fileManager)
        guard fileManager.fileExists(atPath: path) else {
            return ("The script is no longer at \(path).", "launch failed: executable does not exist", path)
        }
        guard fileManager.isExecutableFile(atPath: path) else {
            return ("The script at \(path) may not be run as a program.", "launch failed: executable is not runnable", path)
        }
        return nil
    }

    /// Returns what went wrong, in words for the person, or nil when the hook is off or finished well.
    @discardableResult
    func executeIfConfigured(event: MeetingHookEvent, config: AppConfig) -> String? {
        guard config.meetingHookEnabled else { return nil }

        if let problem = Self.problem(enabled: true, storedPath: config.meetingHookPath, fileManager: fileManager) {
            writeLog(problem.log, path: problem.path)
            return problem.message
        }
        let trimmedPath = MovedSkillPaths.hookScript(config.meetingHookPath.trimmingCharacters(in: .whitespacesAndNewlines), fileManager: fileManager)

        let payloadData: Data
        do {
            payloadData = try JSONEncoder().encode(event)
        } catch {
            writeLog("encoding failed: id=\(event.id)", detail: "error=\(error.localizedDescription)")
            return "The meeting could not be handed to the script."
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: trimmedPath)
        process.arguments = MovedSkillPaths.hookArguments(trimmedPath, database: supportDirectory.appendingPathComponent("transcriber.db"))
        process.currentDirectoryURL = supportDirectory
        process.standardOutput = FileHandle.nullDevice
        let standardErrorPipe = Pipe()
        let standardErrorBuffer = BoundedOutputBuffer(capacity: Self.maxLoggedStandardErrorBytes)
        let standardErrorDrained = DispatchSemaphore(value: 0)
        standardErrorPipe.fileHandleForReading.readabilityHandler = { handle in
            let chunk = handle.availableData
            if chunk.isEmpty {
                handle.readabilityHandler = nil
                standardErrorDrained.signal()
                return
            }
            standardErrorBuffer.append(chunk)
        }
        process.standardError = standardErrorPipe

        let inputPipe = Pipe()
        process.standardInput = inputPipe

        let terminationSemaphore = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in
            terminationSemaphore.signal()
        }

        do {
            try process.run()
        } catch {
            standardErrorPipe.fileHandleForReading.readabilityHandler = nil
            writeLog("launch failed: id=\(event.id)", path: trimmedPath, detail: "error=\(error.localizedDescription)")
            return "The script could not be started: \(error.localizedDescription)"
        }

        let timeoutSeconds = max(config.meetingHookTimeoutSeconds, 1)
        writeLog("started: id=\(event.id)", path: trimmedPath, outcome: "timeout=\(timeoutSeconds)s")

        let writeHandle = inputPipe.fileHandleForWriting
        // Write stdin off the caller at user-initiated priority so the payload and pipe close are
        // not starved behind background work, and a hook that never reads stdin cannot block the caller.
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            // A hook that stops reading its input must see a broken pipe so the
            // app is never taken down by SIGPIPE.
            _ = fcntl(writeHandle.fileDescriptor, F_SETNOSIGPIPE, 1)
            do {
                try writeHandle.write(contentsOf: payloadData)
            } catch {
                self.writeLog("stdin write failed: id=\(event.id)", path: trimmedPath, detail: "error=\(error.localizedDescription)")
            }
            self.closeInputPipe(inputPipe, event: event, path: trimmedPath)
        }

        if terminationSemaphore.wait(timeout: .now() + .seconds(timeoutSeconds)) == .timedOut {
            terminate(process: process, semaphore: terminationSemaphore)
            writeLog("timed out: id=\(event.id)", path: trimmedPath, outcome: "timeout=\(timeoutSeconds)s", detail: standardErrorExcerpt(from: standardErrorBuffer))
            drainStandardError(from: standardErrorPipe, drained: standardErrorDrained)
            return "The script did not finish within \(timeoutSeconds) seconds and was stopped."
        }

        drainStandardError(from: standardErrorPipe, drained: standardErrorDrained)

        let status = process.terminationStatus
        let reason = process.terminationReason
        switch reason {
        case .exit:
            if status == 0 {
                writeLog("completed: id=\(event.id)", path: trimmedPath, outcome: "exit=0")
                return nil
            } else {
                writeLog("failed: id=\(event.id)", path: trimmedPath, outcome: "exit=\(status)", detail: standardErrorExcerpt(from: standardErrorBuffer))
            }
        case .uncaughtSignal:
            writeLog("failed: id=\(event.id)", path: trimmedPath, outcome: "signal=\(status)", detail: standardErrorExcerpt(from: standardErrorBuffer))
        @unknown default:
            writeLog("failed: id=\(event.id)", path: trimmedPath, outcome: "exit=\(status)", detail: standardErrorExcerpt(from: standardErrorBuffer))
        }
        return "The script stopped with an error."
    }

    /// The target a signal goes to when the hook overruns its timeout: the group
    /// the hook leads, so a child that ignores the signal cannot outlive it, and
    /// otherwise the hook alone. Pid 1 never becomes a negative target, which
    /// would signal every process the app is allowed to signal.
    static func groupKillTarget(pid: pid_t, processGroup: pid_t) -> pid_t {
        guard pid > 1, processGroup == pid else { return pid }
        return -pid
    }

    private func terminate(process: Process, semaphore: DispatchSemaphore) {
        guard process.isRunning else { return }
        let identifier = process.processIdentifier
        let target = Self.groupKillTarget(pid: identifier, processGroup: getpgid(identifier))
        kill(target, SIGTERM)
        let leaderExited = semaphore.wait(timeout: .now() + .seconds(1)) == .success
        if target < 0 {
            // A child that survived SIGTERM would keep the hook's work alive.
            kill(target, SIGKILL)
        } else if !leaderExited, process.isRunning {
            kill(identifier, SIGKILL)
        }
        if !leaderExited {
            _ = semaphore.wait(timeout: .now() + .seconds(1))
        }
    }

    private func closeInputPipe(_ inputPipe: Pipe, event: MeetingHookEvent, path: String) {
        do {
            try inputPipe.fileHandleForWriting.close()
        } catch {
            writeLog("stdin close failed: id=\(event.id)", path: path, detail: "error=\(error.localizedDescription)")
        }
    }

    /// Stops reading after a bounded wait so a child that still holds the pipe
    /// gets a broken pipe on its next write instead of stalling the caller.
    private func drainStandardError(from pipe: Pipe, drained: DispatchSemaphore) {
        _ = drained.wait(timeout: .now() + .seconds(Self.stderrDrainSeconds))
        pipe.fileHandleForReading.readabilityHandler = nil
        do {
            try pipe.fileHandleForReading.close()
        } catch {
            writeLog("stderr capture failed:", detail: "error=\(error.localizedDescription)")
        }
    }

    private func standardErrorExcerpt(from buffer: BoundedOutputBuffer) -> String {
        guard let value = buffer.stringValue() else { return "" }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let singleLine = trimmed
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\n", with: "\\n")
        return "stderr=\(singleLine)"
    }

    private func rotateLogIfNeeded() {
        do {
            let attributes = try fileManager.attributesOfItem(atPath: logURL.path)
            guard let size = attributes[.size] as? NSNumber, size.uint64Value > Self.maxLogBytes else {
                return
            }
            let rotatedURL = supportDirectory.appendingPathComponent("meeting-hook.log.1")
            if fileManager.fileExists(atPath: rotatedURL.path) {
                try fileManager.removeItem(at: rotatedURL)
            }
            try fileManager.moveItem(at: logURL, to: rotatedURL)
        } catch {
            let nsError = error as NSError
            if nsError.domain == NSCocoaErrorDomain && nsError.code == NSFileNoSuchFileError {
                // The first write has no log file yet, so there is nothing to rotate.
                return
            }
            // The append continues to the existing file, so a failed rotation
            // is reported on stderr instead of being swallowed.
            fputs("[meeting-hook] log rotation failed: \(error)\n", stderr)
        }
    }

    /// Writes one line to `meeting-hook.log` and its harmless part to the system log. The path
    /// holds the account name and the detail can hold what a script printed about a meeting, so
    /// those two stay in the file.
    private func writeLog(_ state: String, path: String? = nil, outcome: String = "", detail: String = "") {
        func entry(_ parts: [String]) -> String {
            let text = parts.filter { !$0.isEmpty }.joined(separator: " ")
            return "[\(Self.iso8601Formatter.string(from: dateProvider()))] \(text)"
        }
        systemLog(entry([state, outcome]))
        let line = entry([state, path.map { "path=\($0)" } ?? "", outcome, detail]) + "\n"

        logQueue.sync {
            do {
                try fileManager.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
                rotateLogIfNeeded()
                if !fileManager.fileExists(atPath: logURL.path) {
                    fileManager.createFile(atPath: logURL.path, contents: nil)
                }
                let handle = try FileHandle(forWritingTo: logURL)
                defer { try? handle.close() }
                try handle.seekToEnd()
                try handle.write(contentsOf: Data(line.utf8))
            } catch {
                fputs("[meeting-hook] log write failed: \(error)\n", stderr)
            }
        }
    }

    private static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()
}
