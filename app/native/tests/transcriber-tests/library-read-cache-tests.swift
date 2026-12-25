// ───────────────────────────────────────────────────────────────
// MODULE: Library Read Cache Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Darwin
import Foundation
import SQLite3
import Testing
import TranscriberCore
@testable import TranscriberApp

/// The body runs without a pause, so no other suite on the main actor can take the one shared
/// connection halfway, and the figures task syncAppState starts waits for this body to end.
@MainActor
@Suite("Library read cache", .serialized)
struct LibraryReadCacheTests {
    /// One invented transcript of about the wanted length, built once and shared by every meeting.
    private static func transcript(characters: Int) -> String {
        var lines: [String] = []
        var count = 0
        var line = 0
        while count < characters {
            let entry = "[\(line)] You: an invented sentence about the agenda and the plan, number \(line).\n"
            lines.append(entry)
            count += entry.count
            line += 1
        }
        return lines.joined()
    }

    private static func instructions() -> Double {
        var info = rusage_info_v4()
        _ = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(getpid(), RUSAGE_INFO_V4, $0)
            }
        }
        return Double(info.ri_instructions)
    }

    private static func milliseconds() -> Double {
        Double(DispatchTime.now().uptimeNanoseconds) / 1e6
    }

    @Test("an unchanged refresh reads nothing and every write shows at the next refresh")
    func unchangedRefreshReadsNothing() throws {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-read-cache-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()

        // Two hundred meetings of sixty thousand characters, about twelve megabytes a refresh.
        let start = Date(timeIntervalSince1970: 1_750_000_000)
        let transcript = Self.transcript(characters: 60_000)
        var meetings: [Int64] = []
        for index in 0..<200 {
            let when = start.addingTimeInterval(-Double(index) * 5_400)
            meetings.append(try store.insertMeeting(
                title: "Invented meeting \(index)", calendarEventID: nil,
                startTime: when, endTime: when.addingTimeInterval(1_800),
                rawTranscript: transcript, formattedNotes: "## Summary\n\nInvented notes \(index).",
                micAudioPath: nil, systemAudioPath: nil))
        }
        try store.insertDictation(
            text: "An invented dictation", durationSeconds: 1,
            targetAppName: "Invented Editor", targetAppBundleID: "com.invented.editor",
            startedAt: start, endedAt: start)

        // The app does this in start(), which has far more side effects than this test wants.
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        defer { MainThreadReads.shared.stop() }
        #expect(store.keptLibraryVersion() != nil, "the kept connection is there, or this test proves nothing")

        let configStore = makeTestConfigStore(supportDirectory: support)
        var config = AppConfig()
        config.showFloatingIndicator = false
        config.iCloudSyncEnabled = false
        configStore.save(config)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: configStore,
            downloadedBackendOptions: { [] })
        let state = controller.appState
        let scope = store.resolvedDatabaseURL.path
        func storeReads() -> Int { PerformanceCounters.value(.syncAppStateStoreRead, scope: scope) }

        // The first refresh reads every list once.
        var before = storeReads()
        let firstInstructions = Self.instructions()
        let firstMS = Self.milliseconds()
        controller.syncAppState()
        let firstUsed = Self.instructions() - firstInstructions
        let firstWaited = Self.milliseconds() - firstMS
        #expect(storeReads() - before == 9, "the first refresh reads each of the nine lists once")
        #expect(state.meetingRows.count == 200)
        #expect(state.dictationRows.count == 1)
        #expect(state.dictationTargetApplications.map(\.name) == ["Invented Editor"])

        // The second refresh finds nothing changed and reads nothing again.
        before = storeReads()
        let secondInstructions = Self.instructions()
        let secondMS = Self.milliseconds()
        controller.syncAppState()
        let secondUsed = Self.instructions() - secondInstructions
        let secondWaited = Self.milliseconds() - secondMS
        #expect(storeReads() - before == 0, "an unchanged refresh reads nothing again")
        // Printed and not judged, because a busy neighbour moves both. The count above is the proof.
        print("REFRESH ms first=\(String(format: "%.1f", firstWaited)) second=\(String(format: "%.1f", secondWaited))")
        print("REFRESH instructions first=\(firstUsed) second=\(secondUsed)")
        // A new title shows at the next refresh.
        try store.updateMeetingTitle(id: meetings[0], title: "Renamed in test")
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.meetingRows.first { $0.id == meetings[0] }?.title == "Renamed in test")

        // New notes show at the next refresh.
        try store.updateMeetingNotes(id: meetings[1], formattedNotes: "Notes written in test")
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.meetingRows.first { $0.id == meetings[1] }?.formattedNotes == "Notes written in test")

        // A new transcript shows at the next refresh.
        try store.updateMeetingTranscript(id: meetings[2], rawTranscript: "Transcript written in test")
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.meetingRows.first { $0.id == meetings[2] }?.rawTranscript == "Transcript written in test")

        // A new meeting shows at the next refresh.
        let newcomer = try store.insertMeeting(
            title: "Newest invented meeting", calendarEventID: nil,
            startTime: start.addingTimeInterval(10_000), endTime: start.addingTimeInterval(11_800),
            rawTranscript: "New transcript", formattedNotes: "New notes",
            micAudioPath: nil, systemAudioPath: nil)
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.meetingRows.first?.id == newcomer)
        #expect(state.totalMeetingCount == 201)

        // A deleted meeting is gone at the next refresh.
        try store.deleteMeeting(id: meetings[3])
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(!state.meetingRows.contains { $0.id == meetings[3] })
        #expect(state.totalMeetingCount == 200)

        // A new folder shows, and opening it reads with the new folder argument.
        let folderID = try store.createFolder(name: "Invented folder")
        try store.moveMeeting(id: meetings[4], toFolder: folderID)
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.folders.map(\.name).contains("Invented folder"))
        state.selectedFolderID = folderID
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0, "a changed folder reads with the new arguments")
        #expect(state.meetingRows.map(\.id) == [meetings[4]])
        state.selectedFolderID = nil
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.meetingRows.count == 200)

        // A person shows at the next refresh.
        try store.attachMeetingParticipant(
            meetingID: meetings[5],
            participant: MeetingParticipantDraft(
                participantIdentifier: "manual:invented-person", displayName: "Invented Person"))
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.browserPeople[meetings[5]]?.map(\.displayName) == ["Invented Person"])

        // A new dictation shows at the next refresh.
        try store.insertDictation(
            text: "Second invented dictation", durationSeconds: 2,
            startedAt: start.addingTimeInterval(20_000), endedAt: start.addingTimeInterval(20_002))
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.dictationRows.contains { $0.rawText == "Second invented dictation" })

        // A changed filter reads with the new arguments.
        state.dictationFromDate = "2026-01-01T00:00:00Z"
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0, "a changed date filter reads with the new arguments")
        #expect(state.dictationRows.isEmpty)
        state.dictationFromDate = nil
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.dictationRows.count == 2)
        state.timelineApplicationFilter = DictationTargetApplication(
            name: "Invented Editor", bundleID: "com.invented.editor")
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0, "a changed application filter reads with the new arguments")
        state.timelineApplicationFilter = nil
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)

        // A write by a second store on the same file shows at the next refresh.
        let other = DictationStore(databaseURL: store.resolvedDatabaseURL)
        try other.updateMeetingTitle(id: meetings[6], title: "Written by another store")
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.meetingRows.first { $0.id == meetings[6] }?.title == "Written by another store")

        // A write by a raw second connection shows at the next refresh.
        var raw: OpaquePointer?
        #expect(sqlite3_open_v2(store.resolvedDatabaseURL.path, &raw, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK)
        sqlite3_busy_timeout(raw, 5_000)
        #expect(sqlite3_exec(raw, "UPDATE meetings SET title = 'Written raw' WHERE id = \(meetings[7])", nil, nil, nil) == SQLITE_OK)
        sqlite3_close(raw)
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0)
        #expect(state.meetingRows.first { $0.id == meetings[7] }?.title == "Written raw")

        // A replaced connection reads again, because its version compares only to itself.
        MainThreadReads.shared.stop()
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)
        #expect(store.keptLibraryVersion() != nil)
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before > 0, "a replaced connection reads again")
        #expect(state.meetingRows.count == 200)

        // Rows the state took by hand come back through the same assignment, kept or read.
        let rowCount = state.meetingRows.count
        state.meetingRows = []
        before = storeReads()
        controller.syncAppState()
        #expect(storeReads() - before == 0, "the kept result is assigned again without a store read")
        #expect(state.meetingRows.count == rowCount)
    }
}
