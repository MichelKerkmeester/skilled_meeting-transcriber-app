// ───────────────────────────────────────────────────────────────
// MODULE: Meetings End Commands
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore
import TranscriberApp

// MARK: - 2. SPLIT PAYLOAD
struct MeetingSplitSegmentRow: Encodable {
    let index: Int
    let startSeconds: Double
    let endSeconds: Double
    let startClock: String
    let endClock: String
    let durationSeconds: Double
    let title: String
    let lineCount: Int
    let estimateBytes: Int64
}

struct MeetingSplitPayload: Encodable {
    let meetingID: Int64
    let dryRun: Bool
    let changed: Bool
    let cuts: [Double]
    let cutsClock: [String]
    let segmentCount: Int
    let segments: [MeetingSplitSegmentRow]
    let totalLineCount: Int
    let keptLineCount: Int
    let movedLineCount: Int
    let estimatedBytes: Int64
    let backupPath: String?
    let undoPath: String?
    let segmentMeetingIDs: [Int64]
    let summary: String
}

// MARK: - 3. SPLIT RUNNER
enum MeetingsSplitRunner {
    static func request(
        at: String?,
        detectSilence: Bool,
        minSilence: Double,
        apply: Bool,
        force: Bool
    ) throws -> MeetingSplitRequest {
        var cuts: [TimeInterval] = []
        if let at {
            for part in at.split(separator: ",") {
                guard let seconds = MeetingSplitService.parseClock(String(part)) else {
                    throw CLIError.invalidInput(
                        "The cut \(part) is not a clock time.",
                        fix: "Pass cuts as HH:mm:ss separated by commas, such as --at 00:20:00,00:40:00."
                    )
                }
                cuts.append(seconds)
            }
        }
        guard (at != nil) != detectSilence else {
            throw CLIError.invalidInput(
                "Choose one cut source.",
                fix: "Pass --at HH:mm:ss,... or --detect-silence, not both."
            )
        }
        guard !detectSilence || minSilence > 0 else {
            throw CLIError.invalidInput("--min-silence must be greater than zero.", fix: "Pass a value such as --min-silence 90.")
        }
        return MeetingSplitRequest(
            cuts: cuts,
            detectSilence: detectSilence,
            minSilence: minSilence,
            apply: apply,
            force: force
        )
    }

    static func run(
        meetingID: Int64,
        request: MeetingSplitRequest,
        store: DictationStore,
        service: MeetingSplitService? = nil
    ) throws -> MeetingSplitPayload {
        let service = service ?? MeetingSplitService(store: store)
        let result = try service.run(meetingID: meetingID, request: request)
        let totalBytes = max(0, result.plan.estimatedBytes)
        let totalDuration = max(0.001, result.plan.originalDuration)
        let rows = result.plan.segments.map { segment in
            MeetingSplitSegmentRow(
                index: segment.index,
                startSeconds: segment.start,
                endSeconds: segment.end,
                startClock: MeetingSplitService.clockString(segment.start),
                endClock: MeetingSplitService.clockString(segment.end),
                durationSeconds: segment.duration,
                title: segment.title,
                lineCount: segment.lineCount,
                estimateBytes: Int64(Double(totalBytes) * segment.duration / totalDuration)
            )
        }
        return MeetingSplitPayload(
            meetingID: result.plan.meetingID,
            dryRun: result.dryRun,
            changed: result.changed,
            cuts: result.plan.cuts,
            cutsClock: result.plan.cuts.map(MeetingSplitService.clockString),
            segmentCount: result.plan.segmentCount,
            segments: rows,
            totalLineCount: result.plan.totalLineCount,
            keptLineCount: result.plan.keptLineCount,
            movedLineCount: result.plan.movedLineCount,
            estimatedBytes: totalBytes,
            backupPath: result.backupPath,
            undoPath: result.undoPath,
            segmentMeetingIDs: result.segmentMeetingIDs,
            summary: result.summaryMessage
        )
    }
}

// MARK: - 4. SIGNALS PAYLOAD
struct MeetingSignalsPayload: Encodable {
    let samples: [MeetingSignalSample]
    let groups: [String]
    let bundle: String?
    let watch: Bool
    let followLog: Bool
    let liveCallSignal: String?
}

// MARK: - 5. SIGNALS RUNNER
enum MeetingsSignalsRunner {
    static let signalGroups = [
        "assertions", "micClients", "cameraBundleIDs", "room", "defaultOutputRunning", "callSignal"
    ]

    static func samples(
        probe: MeetingSignalProbe,
        bundle: String?,
        watch: Bool,
        seconds: Double,
        now: @escaping () -> Date = Date.init,
        sleep: @escaping (TimeInterval) async throws -> Void = { seconds in
            try await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
        }
    ) async -> [MeetingSignalSample] {
        let first = probe.sample(bundle: bundle, now: now())
        guard watch else { return [first] }
        var result = [first]
        var elapsed: TimeInterval = 0
        while elapsed < seconds {
            do { try await sleep(1) } catch { break }
            elapsed += 1
            result.append(probe.sample(bundle: bundle, now: now()))
        }
        return result
    }

    /// Reads the latest call_signal line from the unified log. Read-only and
    /// bounded to a short recent window so the command never waits on a stream.
    static func latestCallSignalLine() -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/log")
        process.arguments = [
            "show", "--last", "5s", "--style", "compact",
            "--predicate", "subsystem == \"com.skilled.transcriber.native\" AND category == \"MeetingDetection\" AND eventMessage CONTAINS \"call_signal\""
        ]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard let text = String(data: data, encoding: .utf8) else { return nil }
            return text.split(separator: "\n")
                .map(String.init)
                .last { $0.contains("call_signal") }
        } catch {
            return nil
        }
    }
}
