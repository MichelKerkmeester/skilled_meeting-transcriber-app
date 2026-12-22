// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Transcript Repair Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberCLI
@testable import TranscriberApp

@Suite("Meeting transcript repair")
struct MeetingTranscriptRepairTests {
    private let echoText = "we will review the quarterly budget tomorrow morning"
    private let localText = "i will bring the lantern sketches to the table"

    private var standardTranscript: String {
        [
            "[10:00:00] Speaker 1: \(echoText)",
            "[10:00:04] You: \(echoText)",
            "[10:00:09] You: \(localText)",
        ].joined(separator: "\n")
    }

    private func makeFixture(
        transcript: String,
        savedRecordingPath: String? = nil
    ) throws -> (store: DictationStore, meetingID: Int64, directory: URL, support: URL) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcript-repair-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let support = directory.appendingPathComponent("support", isDirectory: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let meetingID = try store.insertMeeting(
            title: "Synthetic repair fixture",
            calendarEventID: nil,
            startTime: Date(timeIntervalSince1970: 1_700_000_000),
            endTime: Date(timeIntervalSince1970: 1_700_000_060),
            rawTranscript: transcript,
            formattedNotes: "## Summary\n- Unchanged notes",
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: savedRecordingPath
        )
        return (store, meetingID, directory, support)
    }

    private func backupFiles(in support: URL) -> [URL] {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: support,
            includingPropertiesForKeys: nil
        ) else { return [] }
        return urls.filter { $0.lastPathComponent.hasPrefix("transcript-backup-") }
    }

    @Test("dry run reports the same counts and writes nothing")
    func dryRunReportsCountsWithoutWriting() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let request = MeetingTranscriptRepairRequest(mode: .filter, apply: false)

        let dry = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: request,
            supportDirectory: fixture.support
        )
        #expect(!dry.applied)
        #expect(dry.backup == nil)
        #expect(dry.keptMicLines == 1)
        #expect(dry.droppedLines == 1)
        #expect(dry.droppedWords == 8)
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript == standardTranscript)

        let applied = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )
        #expect(applied.keptMicLines == dry.keptMicLines)
        #expect(applied.droppedLines == dry.droppedLines)
        #expect(applied.droppedWords == dry.droppedWords)
    }

    @Test("apply writes one backup and one transcript change and prints the undo")
    func applyWritesOneBackupAndOneTranscriptChange() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )

        #expect(result.applied)
        #expect(result.mode == "filter")
        let backup = try #require(result.backup)
        #expect(try String(contentsOfFile: backup, encoding: .utf8) == standardTranscript)
        #expect(result.undo.contains(backup))
        #expect(backupFiles(in: fixture.support).count == 1)

        let updated = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(updated.rawTranscript.contains("[10:00:00] Speaker 1: \(echoText)"))
        #expect(updated.rawTranscript.contains("[10:00:09] You: \(localText)"))
        #expect(!updated.rawTranscript.contains("[10:00:04] You: \(echoText)"))
        #expect(updated.formattedNotes == "## Summary\n- Unchanged notes")
    }

    @Test("a second apply is a no-op and writes no backup")
    func secondApplyIsANoOp() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let request = MeetingTranscriptRepairRequest(mode: .filter, apply: true)

        _ = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: request,
            supportDirectory: fixture.support
        )
        let afterFirst = try #require(try fixture.store.meeting(id: fixture.meetingID)).rawTranscript
        let second = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: request,
            supportDirectory: fixture.support
        )

        #expect(!second.applied)
        #expect(second.backup == nil)
        #expect(backupFiles(in: fixture.support).count == 1)
        let afterSecond = try #require(try fixture.store.meeting(id: fixture.meetingID)).rawTranscript
        #expect(afterSecond == afterFirst)
    }

    @Test("a missing recording in recording mode refuses with a fix and writes nothing")
    func missingRecordingInRecordingModeRefuses() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        do {
            _ = try await MeetingTranscriptRepair.repair(
                store: fixture.store,
                meetingID: fixture.meetingID,
                request: MeetingTranscriptRepairRequest(mode: .recording, apply: true),
                supportDirectory: fixture.support
            )
            Issue.record("Expected a missing recording refusal")
        } catch let error as MeetingTranscriptRepairError {
            #expect(error == .missingRecording(fixture.meetingID))
            #expect(error.errorDescription?.contains("recording") == true)
            #expect(error.recoverySuggestion?.contains("--mode filter") == true)
        }
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript == standardTranscript)
    }

    private func unsafeTranscript() -> String {
        [
            "[10:00:00] Speaker 1: we will review the quarterly budget tomorrow morning with the whole team",
            "[10:00:04] You: we will review the quarterly budget tomorrow morning with the whole team",
            "[10:00:09] You: i will bring sketches",
        ].joined(separator: "\n")
    }

    @Test("a drop above 60 percent of microphone words refuses without force")
    func dropAboveSixtyPercentRefusesWithoutForce() async throws {
        let transcript = unsafeTranscript()
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        do {
            _ = try await MeetingTranscriptRepair.repair(
                store: fixture.store,
                meetingID: fixture.meetingID,
                request: MeetingTranscriptRepairRequest(mode: .filter, apply: true, force: false),
                supportDirectory: fixture.support
            )
            Issue.record("Expected the 60 percent guard to refuse")
        } catch let error as MeetingTranscriptRepairError {
            #expect(error == .unsafeDrop(droppedWords: 12, totalMicWords: 16))
            #expect(error.errorDescription?.contains("60 percent") == true)
            #expect(error.recoverySuggestion?.contains("--force") == true)
        }
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript == transcript)
    }

    @Test("force applies a repair above 60 percent of microphone words")
    func forceAppliesRepairAboveSixtyPercentDrop() async throws {
        let transcript = unsafeTranscript()
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true, force: true),
            supportDirectory: fixture.support
        )
        #expect(result.applied)
        #expect(result.droppedWords == 12)
        #expect(result.backup != nil)
        #expect(backupFiles(in: fixture.support).count == 1)
        let updated = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(updated.rawTranscript.contains("[10:00:09] You: i will bring sketches"))
        #expect(!updated.rawTranscript.contains("[10:00:04] You:"))
    }

    @Test("a stale transcript fails the compare-and-swap refusal and removes the backup")
    func staleTranscriptCompareAndSwapRefuses() async throws {
        let fixture = try makeFixture(transcript: standardTranscript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let store = fixture.store
        let meetingID = fixture.meetingID

        do {
            _ = try await MeetingTranscriptRepair.repair(
                store: store,
                meetingID: meetingID,
                request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
                supportDirectory: fixture.support,
                recordingTranscript: nil,
                beforeCommit: {
                    try store.updateMeetingTranscript(id: meetingID, rawTranscript: "changed after the read")
                }
            )
            Issue.record("Expected a stale transcript refusal")
        } catch let error as MeetingTranscriptRepairError {
            #expect(error == .staleTranscript)
        }
        #expect(backupFiles(in: fixture.support).isEmpty)
        let current = try #require(try store.meeting(id: meetingID))
        #expect(current.rawTranscript == "changed after the read")
    }

    @Test("filter mode keeps in-person mic-only transcript lines")
    func filterModeKeepsInPersonMicOnlyTranscriptLines() async throws {
        let transcript = [
            "[10:00:00] You: i will bring the lantern sketches",
            "[10:00:05] You: we can meet at the north entrance",
        ].joined(separator: "\n")
        let fixture = try makeFixture(transcript: transcript)
        defer { try? FileManager.default.removeItem(at: fixture.directory) }

        let result = try await MeetingTranscriptRepair.repair(
            store: fixture.store,
            meetingID: fixture.meetingID,
            request: MeetingTranscriptRepairRequest(mode: .filter, apply: true),
            supportDirectory: fixture.support
        )
        #expect(result.keptMicLines == 2)
        #expect(result.droppedLines == 0)
        #expect(result.droppedWords == 0)
        #expect(!result.applied)
        #expect(backupFiles(in: fixture.support).isEmpty)
        let unchanged = try #require(try fixture.store.meeting(id: fixture.meetingID))
        #expect(unchanged.rawTranscript.contains("[10:00:00] You: i will bring the lantern sketches"))
        #expect(unchanged.rawTranscript.contains("[10:00:05] You: we can meet at the north entrance"))
    }

    @Test("repair result follows the CLI JSON envelope")
    func repairResultFollowsCLIJSONEnvelope() throws {
        let result = MeetingTranscriptRepairResult(
            applied: true,
            mode: "filter",
            keptLines: 1,
            droppedLines: 1,
            totalMicLines: 2,
            keptMicLines: 1,
            droppedSentences: 1,
            droppedWords: 8,
            droppedCharacters: 55,
            backup: "/tmp/transcript-backup-42-before-bleed.txt",
            undo: "Undo: restore /tmp/transcript-backup-42-before-bleed.txt as the meeting transcript."
        )
        let envelope = SuccessEnvelope(
            command: "transcriber-cli meetings repair-transcript",
            data: result,
            meta: MetaBody(schemaVersion: 1, generatedAt: "2026-12-16T00:00:00Z", dbPath: "/tmp/transcriber.db", warnings: [])
        )
        let data = try JSONEncoder().encode(envelope)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["ok"] as? Bool == true)
        #expect(json["command"] as? String == "transcriber-cli meetings repair-transcript")
        let payload = try #require(json["data"] as? [String: Any])
        #expect(payload["applied"] as? Bool == true)
        #expect(payload["mode"] as? String == "filter")
        #expect(payload["keptLines"] as? Int == 1)
        #expect(payload["droppedLines"] as? Int == 1)
        #expect(payload["droppedWords"] as? Int == 8)
        #expect((payload["backup"] as? String)?.contains("transcript-backup") == true)
        #expect((payload["undo"] as? String)?.contains("transcript-backup") == true)
        let meta = try #require(json["meta"] as? [String: Any])
        #expect(meta["schemaVersion"] as? Int == 1)
    }
}
