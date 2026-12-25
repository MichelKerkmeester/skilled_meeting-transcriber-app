// ───────────────────────────────────────────────────────────────
// MODULE: Identity Migration Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
@testable import TranscriberApp
@testable import TranscriberCLI
@testable import TranscriberCore

private final class MemoryVault: CredentialVault, @unchecked Sendable {
    var items: [String: Data] = [:]
    var denied: Set<String> = []
    func read(_ account: String) throws -> Data? {
        if denied.contains(account) { throw CredentialVaultError.unavailable }
        return items[account]
    }
    func write(_ data: Data, account: String) throws { items[account] = data }
    func remove(_ account: String) throws { items[account] = nil }
}

private struct Interrupted: Error {}

/// One home folder of its own, with the earlier library inside it.
private final class Home {
    typealias Table = LegacyIdentityTable
    let root: URL
    var environment: IdentityBootstrap.Environment
    let legacyVault = MemoryVault()
    let currentVault = MemoryVault()
    var legacyDefaults: [String: Any] = [:]
    var currentDefaults: [String: Any] = [:]
    var manager: FileManager { .default }

    init(name: String = "home") throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("identity-\(name)-\(UUID().uuidString)", isDirectory: true)
        let support = root.appendingPathComponent("Library/Application Support", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        environment = IdentityBootstrap.Environment(
            applicationSupport: support,
            modelRoots: [(root.appendingPathComponent(".cache/\(Table.cacheFolderName)/models"), root.appendingPathComponent(".cache/transcriber/models"))],
            sharedMarkerRoots: [support.appendingPathComponent("FluidAudio/Models")],
            fileCopies: [(root.appendingPathComponent(".config/\(Table.cacheFolderName)/google-oauth.json"), root.appendingPathComponent(".config/transcriber/google-oauth.json"))],
            legacyDefaults: { [:] }, currentDefaults: { [:] }, setDefault: { _, _ in },
            legacyVault: { _ in MemoryVault() }, currentVault: currentVault, oldestTokens: { nil },
            isLegacyAppRunning: { false }, availableBytes: { _ in nil })
        environment.log = { _ in }
        environment.legacyDefaults = { [unowned self] in legacyDefaults }
        environment.currentDefaults = { [unowned self] in currentDefaults }
        environment.setDefault = { [unowned self] in currentDefaults[$0] = $1 }
        environment.legacyVault = { [legacyVault] _ in legacyVault }
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    var legacy: URL { environment.legacyRoot }
    var current: URL { environment.currentRoot }
    var legacyDatabase: URL { legacy.appendingPathComponent(Table.databaseName) }
    var database: URL { current.appendingPathComponent("transcriber.db") }

    func put(_ path: String, _ text: String = "x", in base: URL? = nil) throws {
        let url = (base ?? legacy).appendingPathComponent(path)
        try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    func text(_ path: String, in base: URL? = nil) -> String? {
        try? String(contentsOf: (base ?? current).appendingPathComponent(path), encoding: .utf8)
    }

    func exists(_ url: URL) -> Bool { manager.fileExists(atPath: url.path) }

    /// A small library: settings and a database with one meeting.
    func makeLibrary() throws {
        try put("config.json", #"{"menu_bar_icon":"\#(Table.token)","kept_key":"\#(Table.token) stays in my words"}"#)
        try sql(legacyDatabase, "CREATE TABLE meetings(id INTEGER PRIMARY KEY, title TEXT, saved_recording_path TEXT);")
        try sql(legacyDatabase, "INSERT INTO meetings VALUES(1,'Weekly','\(legacy.path)/meeting-recordings/a.wav');")
        try put("meeting-recordings/a.wav", "audio")
    }

    /// Path, size, change time and content of every earlier file.
    func fingerprint(_ base: URL? = nil) throws -> [String: String] {
        var result: [String: String] = [:]
        let base = base ?? legacy
        for path in try manager.subpathsOfDirectory(atPath: base.path) {
            let url = base.appendingPathComponent(path)
            let attributes = try manager.attributesOfItem(atPath: url.path)
            let content = attributes[.type] as? FileAttributeType == .typeRegular ? try Data(contentsOf: url).base64EncodedString() : ""
            result[path] = "\(attributes[.modificationDate]!) \(attributes[.posixPermissions]!) \(content)"
        }
        return result
    }

    func stagingLeftovers() throws -> [String] {
        try manager.contentsOfDirectory(atPath: environment.applicationSupport.path).filter { $0.hasPrefix(".") }
    }

    func migrate() -> IdentityBootstrap.Outcome { IdentityBootstrap.ensureReady(environment) }
}

@discardableResult
private func sql(_ url: URL, _ statement: String, keepOpen: Bool = false) throws -> OpaquePointer? {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    var database: OpaquePointer?
    try #require(sqlite3_open(url.path, &database) == SQLITE_OK)
    guard sqlite3_exec(database, statement, nil, nil, nil) == SQLITE_OK else {
        let reason = String(cString: sqlite3_errmsg(database))
        sqlite3_close(database)
        throw IdentityMigrationError.stopped(reason)
    }
    if keepOpen { return database }
    sqlite3_close(database)
    return nil
}

private func value(_ url: URL, _ query: String) -> String? {
    var database: OpaquePointer?, statement: OpaquePointer?
    guard sqlite3_open(url.path, &database) == SQLITE_OK else { return nil }
    defer { sqlite3_finalize(statement); sqlite3_close(database) }
    guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK, sqlite3_step(statement) == SQLITE_ROW,
          let text = sqlite3_column_text(statement, 0) else { return nil }
    return String(cString: text)
}

private func isMigrated(_ outcome: IdentityBootstrap.Outcome) -> Bool {
    if case .migrated = outcome { return true }
    return false
}

@Suite("Identity migration", .serialized)
struct IdentityMigrationTests {
    private typealias Table = LegacyIdentityTable

    // MARK: - States

    @Test("states: a clean install changes nothing on disk")
    func cleanInstall() throws {
        let home = try Home()
        #expect(home.migrate() == .ready)
        #expect(try home.manager.contentsOfDirectory(atPath: home.environment.applicationSupport.path).isEmpty)
        #expect(!IdentityBootstrap.requiresAppLaunch(home.environment))
    }

    @Test("states: an earlier library is copied once, and a second launch leaves later work alone")
    func secondLaunch() throws {
        let home = try Home()
        try home.makeLibrary()
        let before = try home.fingerprint()
        #expect(IdentityBootstrap.hasLibraryToCopy(home.environment))
        #expect(isMigrated(home.migrate()))
        #expect(value(home.database, "SELECT title FROM meetings") == "Weekly")
        try sql(home.database, "INSERT INTO meetings VALUES(2,'New',NULL);")
        #expect(home.migrate() == .ready)
        #expect(value(home.database, "SELECT count(*) FROM meetings") == "2")
        #expect(try home.fingerprint() == before)
        #expect(!IdentityBootstrap.hasLibraryToCopy(home.environment))
    }

    @Test("lock: two launches at the same moment copy the library once")
    func simultaneousLaunches() async throws {
        let home = try Home()
        try home.makeLibrary()
        let environment = home.environment
        nonisolated(unsafe) let shared = environment
        let outcomes = await withTaskGroup(of: IdentityBootstrap.Outcome.self) { group in
            for _ in 0..<4 { group.addTask { IdentityBootstrap.ensureReady(shared) } }
            return await group.reduce(into: []) { $0.append($1) }
        }
        #expect(outcomes.filter(isMigrated).count == 1)
        #expect(outcomes.filter { $0 == .ready }.count == 3)
        #expect(value(home.database, "SELECT count(*) FROM meetings") == "1")
    }

    @Test("states: a running earlier app stops the copy before anything is written")
    func earlierAppRunning() throws {
        let home = try Home()
        try home.makeLibrary()
        home.environment.isLegacyAppRunning = { true }
        #expect(home.migrate() == .legacyAppRunning)
        #expect(!home.exists(home.current))
        home.environment.isLegacyAppRunning = { false }
        #expect(isMigrated(home.migrate()))
    }

    @Test("cliFirst: the command line asks for the app first and creates nothing")
    func commandLineFirst() throws {
        let home = try Home()
        try home.makeLibrary()
        let before = try home.fingerprint(home.environment.applicationSupport)
        let waits = { IdentityBootstrap.requiresAppLaunch(home.environment) }
        let refusal = TranscriberCLI.libraryCopyRefusal(arguments: ["meetings", "list"], variables: [:], needsApp: waits)
        guard case .databaseUnavailable(_, let fix) = refusal else { Issue.record("The command was not refused"); return }
        #expect(fix?.contains("Open Skilled Transcriber once") == true)
        #expect(try home.fingerprint(home.environment.applicationSupport) == before)
        // An explicit library, help and the command list never depend on the copy.
        #expect(TranscriberCLI.libraryCopyRefusal(arguments: ["meetings", "list", "--db-path", "/tmp/a.db"], variables: [:], needsApp: waits) == nil)
        #expect(TranscriberCLI.libraryCopyRefusal(arguments: ["meetings", "list", "--support-dir=/tmp/a"], variables: [:], needsApp: waits) == nil)
        #expect(TranscriberCLI.libraryCopyRefusal(arguments: ["meetings"], variables: ["TRANSCRIBER_SUPPORT_DIR": "/tmp/a"], needsApp: waits) == nil)
        #expect(TranscriberCLI.libraryCopyRefusal(arguments: ["--help"], variables: [:], needsApp: waits) == nil)
        #expect(TranscriberCLI.libraryCopyRefusal(arguments: ["spec"], variables: [:], needsApp: waits) == nil)
        #expect(isMigrated(home.migrate()))
        #expect(TranscriberCLI.libraryCopyRefusal(arguments: ["meetings", "list"], variables: [:], needsApp: waits) == nil)
    }

    @Test("channels: a development folder never sees the earlier library")
    func developmentChannelsStayApart() throws {
        let home = try Home()
        try home.makeLibrary()
        try home.put("config.json", "{}", in: home.environment.applicationSupport.appendingPathComponent("Skilled Transcriber Dev A"))
        #expect(isMigrated(home.migrate()))
        #expect(home.text("config.json", in: home.environment.applicationSupport.appendingPathComponent("Skilled Transcriber Dev A")) == "{}")
        #expect(!IdentityLaunch.isWaitingForLibrary)
    }

    // MARK: - Unsafe sources

    @Test("unsafeLinks: a linked library folder or a link back into it stops the copy", arguments: [true, false])
    func unsafeLinks(rootIsLink: Bool) throws {
        let home = try Home()
        try home.makeLibrary()
        if rootIsLink {
            let real = home.environment.applicationSupport.appendingPathComponent("elsewhere")
            try home.manager.moveItem(at: home.legacy, to: real)
            try home.manager.createSymbolicLink(at: home.legacy, withDestinationURL: real)
        } else {
            try home.manager.createSymbolicLink(at: home.legacy.appendingPathComponent("loop"), withDestinationURL: home.legacy.appendingPathComponent("meeting-recordings"))
        }
        guard case .failed(let reason) = home.migrate() else { Issue.record("The link was followed"); return }
        #expect(reason.contains("link"))
        #expect(!home.exists(home.current))
        #expect(try home.stagingLeftovers().isEmpty)
    }

    @Test("unsafeLinks: a removed feature's file does not hide a link back in the folder read after it",
          arguments: ["Archive", "Models", "meeting-recordings", "zz-last"])
    func linkBehindAnExcludedFile(folder: String) throws {
        let home = try Home()
        try home.makeLibrary()
        for name in ["board.json", "board.corrupt.json", "openrouter-auth.json"] { try home.put(name, "{}") }
        try home.put(folder + "/item.txt", "made up")
        try home.manager.createSymbolicLink(at: home.legacy.appendingPathComponent(folder + "/back"), withDestinationURL: home.legacy)
        guard case .failed = home.migrate() else { Issue.record("The link in \(folder) was missed"); return }
        #expect(!home.manager.fileExists(atPath: home.database.path))
    }

    @Test("quiescence: a change during the copy is picked up, wherever it lands",
          arguments: ["copy meeting-recordings", "staged", "publish"])
    func changeDuringCopyIsPickedUp(step: String) throws {
        let home = try Home()
        try home.makeLibrary()
        let writer = try sql(home.legacyDatabase, "PRAGMA journal_mode=WAL; PRAGMA wal_autocheckpoint=0;", keepOpen: true)
        defer { sqlite3_close(writer) }
        try home.put("dictation-latency.log", "leftover", in: home.current)
        var done = false
        home.environment.checkpoint = { now in
            guard now == step, !done else { return }
            done = true
            // The row reaches the write-ahead log only, after its recording.
            try home.put("meeting-recordings/late.wav", "late audio")
            #expect(sqlite3_exec(writer, "INSERT INTO meetings VALUES(2,'Late','\(home.legacy.path)/meeting-recordings/late.wav');", nil, nil, nil) == SQLITE_OK)
        }
        #expect(isMigrated(home.migrate()))
        #expect(done)
        #expect(value(home.database, "SELECT saved_recording_path FROM meetings WHERE title='Late'") == home.current.path + "/meeting-recordings/late.wav")
        #expect(home.text("meeting-recordings/late.wav") == "late audio")
        #expect(try home.stagingLeftovers().isEmpty)
        #expect(home.migrate() == .ready)
    }

    @Test("quiescence: a library that never comes to rest stops the copy and says what to do")
    func changeWithoutEndStops() throws {
        let home = try Home()
        try home.makeLibrary()
        var round = 0
        home.environment.checkpoint = { step in
            guard step == "staged" else { return }
            round += 1
            try home.put("dictation-latency.log", String(repeating: "x", count: round))
        }
        guard case .failed(let reason) = home.migrate() else { Issue.record("A changing library was published"); return }
        #expect(reason.contains("Close every program"))
        #expect(!home.exists(home.current))
        #expect(try home.stagingLeftovers().isEmpty)
        home.environment.checkpoint = { _ in }
        #expect(isMigrated(home.migrate()))
    }

    @Test("quiescence: the earlier app or a script that starts during the copy stops it", arguments: [true, false])
    func writerStartsDuringCopy(isApp: Bool) throws {
        let home = try Home()
        try home.makeLibrary()
        let before = try home.fingerprint()
        var started = false
        home.environment.checkpoint = { if $0 == "publish" { started = true } }
        if isApp { home.environment.isLegacyAppRunning = { started } } else { home.environment.libraryWriters = { _ in started ? ["python3"] : [] } }
        let outcome = home.migrate()
        #expect(outcome == (isApp ? .legacyAppRunning : .libraryInUse(["python3"])))
        #expect(!home.exists(home.current))
        #expect(try home.stagingLeftovers().isEmpty)
        #expect(try home.fingerprint() == before)
        #expect(IdentityLaunch.notice(for: outcome)?.buttons.first == "Try again")
        #expect(IdentityLaunch.step(after: outcome, choice: 0) == .retry)
        started = false
        home.environment.checkpoint = { _ in }
        #expect(isMigrated(home.migrate()))
    }

    @Test("quiescence: the kernel names a program that has the library open for writing, and no mere reader")
    func openFilesAreSeen() throws {
        let home = try Home()
        try home.makeLibrary()
        func hold(_ redirect: String) throws -> Process {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", "exec 3\(redirect)\"$1\"; echo open; exec sleep 60", "sh", home.legacyDatabase.path]
            let ready = Pipe()
            process.standardOutput = ready
            try process.run()
            _ = ready.fileHandleForReading.readData(ofLength: 5)
            return process
        }
        #expect(IdentityProcesses.writers(below: home.legacy).isEmpty)
        let reader = try hold("<")
        #expect(IdentityProcesses.writers(below: home.legacy).isEmpty)
        let writer = try hold(">>")
        #expect(IdentityProcesses.writers(below: home.legacy).count == 1)
        for process in [reader, writer] { process.terminate(); process.waitUntilExit() }
        #expect(IdentityProcesses.writers(below: home.legacy).isEmpty)
        #expect(IdentityProcesses.isEarlierExecutable("/Applications/Skilled Transcriber.app/Contents/MacOS/\(Table.displayName)"))
        #expect(IdentityProcesses.isEarlierExecutable("/Applications/\(Table.displayName).app/Contents/MacOS/\(Table.token)-cli"))
        #expect(!IdentityProcesses.isEarlierExecutable("/Applications/Skilled Transcriber.app/Contents/MacOS/Transcriber"))
        #expect(!IdentityProcesses.isEarlierExecutable("/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli"))
    }

    @Test("quiescence: a current folder that got a library during the copy is never moved away")
    func currentFolderFillsDuringCopy() throws {
        let home = try Home()
        try home.makeLibrary()
        try home.put("dictation-latency.log", "leftover", in: home.current)
        home.environment.checkpoint = { if $0 == "staged" { try home.put("config.json", "{}", in: home.current) } }
        #expect(home.migrate() == .conflict)
        #expect(home.text("config.json") == "{}")
        #expect(!home.exists(home.environment.backupRoot))
    }

    // MARK: - Journal

    @Test("journal: private, without library values, and refused when it is newer or damaged")
    func journalIsPrivateAndVersioned() throws {
        let home = try Home()
        try home.makeLibrary()
        home.legacyVault.items["chatgpt-auth"] = Data("secret-token".utf8)
        #expect(isMigrated(home.migrate()))
        let mode = try home.manager.attributesOfItem(atPath: home.environment.journalURL.path)[.posixPermissions] as? Int
        let folder = try home.manager.attributesOfItem(atPath: home.environment.journalFolder.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
        #expect(folder == 0o700)
        let text = try String(contentsOf: home.environment.journalURL, encoding: .utf8)
        #expect(!text.contains("secret-token"))
        #expect(!text.contains("Weekly"))
        try Data(text.replacingOccurrences(of: "\"schema\" : 1", with: "\"schema\" : 99").utf8).write(to: home.environment.journalURL)
        guard case .failed(let newer) = home.migrate() else { Issue.record("A newer record was accepted"); return }
        #expect(newer.contains("newer version"))
        try Data("{".utf8).write(to: home.environment.journalURL)
        guard case .failed(let damaged) = home.migrate() else { Issue.record("A damaged record was accepted"); return }
        #expect(damaged.contains("journal.json"))
        #expect(value(home.database, "SELECT title FROM meetings") == "Weekly")
    }

    // MARK: - Data tree

    @Test("dataTree: every entry arrives, removed features do not, and the originals keep every byte")
    func dataTree() throws {
        let home = try Home(name: "häüs with spaces")
        try home.makeLibrary()
        let plain = ["config-backup-20260101.json", "dictionary.json", "onboarding-progress.json", "analytics-word-count.json",
                     "meeting-recordings/videos/v.mp4", "meeting-recordings/audio/b.m4a", "waveform-cache/w.bin",
                     "meeting-markdown-export-index.json", "MeetingDiagnostics/.enabled", "capture-health.json",
                     "dictation-latency.log", "profile.log", "meeting-diarization-failures.log", "quill-recovery/q.json",
                     "Models/m/weights.bin", "ModelLicenses/medasr.json", "litert-cache/c.bin", "unknown-file.xyz",
                     "chatgpt-auth.json", "google-calendar-auth.json", "Ünïcode/ñame.txt"]
        for path in plain { try home.put(path, "{\"value\":\"\(path)\"}") }
        try home.put(Table.token + "-templates.json", #"{"format":"\#(Table.templateFormat)"}"#)
        try home.put(Table.token + "-dictionary.json", "[]")
        try sql(home.legacy.appendingPathComponent(Table.token + "-backup-20260101.db"), "CREATE TABLE meetings(id INTEGER); INSERT INTO meetings VALUES(7);")
        try home.put("damaged-backup.db", "not a database")
        let board = ["board.json", "board.corrupt.json", "board.corrupt-2.json", "board.corrupt-12.json"]
        let excluded = ["openrouter-auth.json"] + board + RetiredFeatureCleanup.folderNames
        for name in board { try home.put(name, "retired-notes") }
        // A name that only comes close is not the Board's and travels.
        try home.put("board.corrupt-x.json", "own file")
        try home.put("openrouter-auth.json", "retired-secret")
        for folder in RetiredFeatureCleanup.folderNames {
            try home.put(folder + "/item.bin", "retired-bytes")
            try sql(home.legacy.appendingPathComponent(folder + "/catalog.sqlite"), "CREATE TABLE items(id INTEGER); INSERT INTO items VALUES(1);")
        }
        for table in RetiredFeatureCleanup.tableNames {
            try sql(home.legacyDatabase, "CREATE TABLE \"\(table)\"(id INTEGER, body TEXT); INSERT INTO \"\(table)\" VALUES(1,'retired-row'); CREATE INDEX \"\(table)_i\" ON \"\(table)\"(id);")
        }
        let before = try home.fingerprint()

        // Leftovers in the target show that nothing of a removed feature reaches the backup folder.
        try home.put("dictation-latency.log", "test run", in: home.current)
        var staged: [String] = []
        home.environment.checkpoint = { step in
            guard step == "staged" else { return }
            let staging = try #require(try home.stagingLeftovers().first)
            staged = try FileManager.default.subpathsOfDirectory(atPath: home.environment.applicationSupport.appendingPathComponent(staging).path)
        }
        #expect(isMigrated(home.migrate()))

        for path in plain { #expect(home.text(path) == "{\"value\":\"\(path)\"}", "\(path) did not arrive") }
        #expect(home.text("transcriber-templates.json") == #"{"format":"transcriber-templates"}"#)
        #expect(home.text("transcriber-dictionary.json") == "[]")
        #expect(value(home.current.appendingPathComponent("transcriber-backup-20260101.db"), "SELECT id FROM meetings") == "7")
        #expect(home.text("damaged-backup.db") == "not a database")
        #expect(home.text("board.corrupt-x.json") == "own file")
        #expect(value(home.database, "SELECT saved_recording_path FROM meetings") == home.current.path + "/meeting-recordings/a.wav")

        #expect(!staged.isEmpty)
        let backups = try home.manager.subpathsOfDirectory(atPath: home.environment.backupRoot.path)
        let arrived = try home.manager.subpathsOfDirectory(atPath: home.current.path)
        for name in excluded {
            for (place, list) in [("staging", staged), ("the backup folder", backups), ("the new folder", arrived)] {
                #expect(!list.contains { $0.contains(name) }, "\(name) reached \(place)")
            }
        }
        for table in RetiredFeatureCleanup.tableNames {
            #expect(value(home.database, "SELECT count(*) FROM sqlite_master WHERE name LIKE '\(table)%'") == "0")
        }
        #expect(try Data(contentsOf: home.database).range(of: Data("retired-row".utf8)) == nil)
        #expect(try home.fingerprint() == before)
    }

    @Test("walRows: rows that exist only in the write-ahead log arrive, and no sidecar is paired with the copy")
    func writeAheadLogRows() throws {
        let home = try Home()
        try home.makeLibrary()
        let writer = try sql(home.legacyDatabase, "PRAGMA journal_mode=WAL; PRAGMA wal_autocheckpoint=0; INSERT INTO meetings VALUES(2,'Only in the log',NULL);", keepOpen: true)
        defer { sqlite3_close(writer) }
        #expect(home.exists(URL(fileURLWithPath: home.legacyDatabase.path + "-wal")))
        let before = try home.fingerprint()
        #expect(isMigrated(home.migrate()))
        #expect(!home.exists(URL(fileURLWithPath: home.database.path + "-wal")))
        #expect(value(home.database, "SELECT title FROM meetings WHERE id=2") == "Only in the log")
        #expect(value(home.database, "PRAGMA integrity_check") == "ok")
        #expect(try home.fingerprint() == before)
    }

    @Test("realSchema: a library the app wrote opens after the copy, searches and points at its copied recording")
    func realSchema() throws {
        let home = try Home()
        try home.put("config.json", "{}")
        try home.put("meeting-recordings/planning.wav", "audio")
        let earlier = try DictationStore(databaseURL: home.legacyDatabase)
        try earlier.migrateIfNeeded()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let id = try earlier.insertMeeting(title: "Quarterly planning", calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(60),
                                           rawTranscript: "We agreed on the \(Table.token) breakfast budget", formattedNotes: "## Budget", micAudioPath: nil, systemAudioPath: nil,
                                           savedRecordingPath: home.legacy.path + "/meeting-recordings/planning.wav")
        let before = try home.fingerprint()
        #expect(isMigrated(home.migrate()))
        let current = try DictationStore(databaseURL: home.database)
        let found = try #require(try current.searchMeetings(query: "breakfast").first)
        #expect(found.id == id)
        // The person's own words keep the former name.
        #expect(found.rawTranscript == "We agreed on the \(Table.token) breakfast budget")
        let recording = try #require(found.savedRecordingPath)
        #expect(recording == home.current.path + "/meeting-recordings/planning.wav")
        #expect(try String(contentsOfFile: recording, encoding: .utf8) == "audio")
        #expect(try home.fingerprint() == before)
    }

    @Test("states: a damaged library database stops the copy and leaves no half library")
    func damagedDatabase() throws {
        let home = try Home()
        try home.put("config.json", "{}")
        try home.put(Table.databaseName, String(repeating: "damage", count: 4000))
        guard case .failed = home.migrate() else { Issue.record("A damaged library was accepted"); return }
        #expect(!home.exists(home.current))
        #expect(try home.stagingLeftovers().isEmpty)
    }

    @Test("searchIndex: damage in an index is repaired in the copy, and the earlier library keeps its bytes",
          arguments: ["global_search_fts", "meeting_people_fts"])
    func damagedSearchIndex(index: String) throws {
        let home = try Home()
        try home.put("config.json", "{}")
        let earlier = try DictationStore(databaseURL: home.legacyDatabase)
        try earlier.migrateIfNeeded()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        try earlier.insertMeeting(title: "Quarterly planning", calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(60),
                                  rawTranscript: "We agreed on the breakfast budget", formattedNotes: "## Budget", micAudioPath: nil, systemAudioPath: nil,
                                  savedRecordingPath: home.legacy.path + "/meeting-recordings/planning.wav")
        _ = try GlobalSearchIndex(databaseURL: home.legacyDatabase)
        try sql(home.legacyDatabase, "INSERT INTO meeting_people(id,display_name) VALUES('person:1','Robin Example');")
        try #require(value(home.legacyDatabase, "SELECT count(*) FROM \(index)_data WHERE id>10") != "0")
        // SQLite protects the tables of an index from this process, so its command line does the damage.
        let shell = Process()
        shell.executableURL = URL(fileURLWithPath: "/usr/bin/sqlite3")
        shell.arguments = ["-cmd", ".dbconfig defensive off", home.legacyDatabase.path, "DELETE FROM \(index)_data WHERE id>10;"]
        shell.standardOutput = FileHandle.nullDevice
        try shell.run()
        shell.waitUntilExit()
        try #require(shell.terminationStatus == 0)
        #expect(value(home.legacyDatabase, "PRAGMA integrity_check") != "ok")
        let before = try home.fingerprint()
        let outcome = home.migrate()
        #expect(isMigrated(outcome), "\(outcome)")
        #expect(value(home.database, "PRAGMA integrity_check") == "ok")
        #expect(value(home.database, "SELECT saved_recording_path FROM meetings") == home.current.path + "/meeting-recordings/planning.wav")
        #expect(try DictationStore(databaseURL: home.database).searchMeetings(query: "breakfast").count == 1)
        #expect(value(home.database, "SELECT count(*) FROM meeting_people_fts WHERE meeting_people_fts MATCH 'Robin'") == "1")
        #expect(try home.fingerprint() == before)
    }

    @Test("retiredBackups: no other database carries a removed feature into the copy, and one left behind is named")
    func retiredDataInOtherDatabases() throws {
        let home = try Home()
        try home.makeLibrary()
        let table = RetiredFeatureCleanup.tableNames[0]
        let retired = "CREATE TABLE \"\(table)\"(body TEXT); INSERT INTO \"\(table)\" VALUES('retired-row'); CREATE TABLE meetings(id INTEGER); INSERT INTO meetings VALUES(7);"
        for path in ["old-backup.db", "old-backup.db.bak", "exports/nested.db"] { try sql(home.legacy.appendingPathComponent(path), retired) }
        try home.put("exports/readme.txt", "kept")
        try home.put("broken.db", "not a database, but it names \(table)")
        try home.put("exports/broken.db", "not a database, but it names \(table)")
        try home.put("harmless.db", "not a database")
        let before = try home.fingerprint()
        let outcome = home.migrate()
        guard case .migrated(let summary) = outcome else { Issue.record("\(outcome)"); return }
        for path in try home.manager.subpathsOfDirectory(atPath: home.current.path) {
            let bytes = (try? Data(contentsOf: home.current.appendingPathComponent(path))) ?? Data()
            #expect(bytes.range(of: Data(table.utf8)) == nil, "\(path) names a removed feature")
        }
        for path in ["old-backup.db", "old-backup.db.bak", "exports/nested.db"] {
            #expect(value(home.current.appendingPathComponent(path), "SELECT id FROM meetings") == "7")
        }
        #expect(home.text("exports/readme.txt") == "kept")
        #expect(home.text("harmless.db") == "not a database")
        #expect(summary.leftBehind.sorted() == ["broken.db", "exports/broken.db"])
        #expect(IdentityLaunch.notice(for: outcome)?.message.contains("exports/broken.db") == true)
        #expect(try home.fingerprint() == before)
    }

    @Test("retiredBackups: a backup that is still being written is copied when it is complete, never as it was")
    func backupStillBeingWritten() throws {
        let home = try Home()
        try home.makeLibrary()
        let backup = home.legacy.appendingPathComponent("zz-backup.db")
        let table = RetiredFeatureCleanup.tableNames[0]
        try sql(backup, "CREATE TABLE \"\(table)\"(body TEXT); CREATE TABLE meetings(id INTEGER);")
        #expect(throws: IdentityMigrationError.self) {
            try IdentityDatabaseCopy.copy(from: backup, to: home.root.appendingPathComponent("out.db"), work: home.root,
                                          rewrite: IdentityRewrite(from: home.legacy, to: home.current, modelRoots: []),
                                          whileReading: { try sql(backup, "INSERT INTO meetings VALUES(1);") })
        }
        var done = false
        home.environment.checkpoint = { step in
            guard step == "copy zz-backup.db", !done else { return }
            done = true
            try sql(backup, "INSERT INTO meetings VALUES(1);")
        }
        #expect(isMigrated(home.migrate()))
        #expect(value(home.current.appendingPathComponent("zz-backup.db"), "SELECT count(*) FROM meetings") == "2")
        #expect(value(home.current.appendingPathComponent("zz-backup.db"), "SELECT count(*) FROM sqlite_master WHERE name='\(table)'") == "0")
    }

    // MARK: - Interruption

    @Test("interruption: every step can stop, and the next launch finishes without losing or doubling a row",
          arguments: ["staging", "copy config.json", "staged", "publish", "renamed", "published", "defaults", "credentials", "models"])
    func interruptedAt(step: String) throws {
        let home = try Home()
        try home.makeLibrary()
        home.legacyDefaults = ["dashboard.zoom.v1": 1.2]
        home.legacyVault.items["provider-config"] = Data("keys".utf8)
        let before = try home.fingerprint()
        home.environment.checkpoint = { if $0 == step { throw Interrupted() } }
        guard case .failed = home.migrate() else { Issue.record("The copy did not stop at \(step)"); return }
        #expect(try home.fingerprint() == before)
        home.environment.checkpoint = { _ in }
        #expect(isMigrated(home.migrate()))
        #expect(value(home.database, "SELECT count(*) FROM meetings") == "1")
        #expect(home.currentDefaults["dashboard.zoom.v1"] as? Double == 1.2)
        #expect(home.currentVault.items["provider-config"] == Data("keys".utf8))
        #expect(try home.stagingLeftovers().isEmpty)
        #expect(try home.fingerprint() == before)
        #expect(home.migrate() == .ready)
    }

    @Test("interruption: a killed copy is cleaned up by its own record, and nothing else is")
    func killedCopy() throws {
        let home = try Home()
        try home.makeLibrary()
        var journal = IdentityBootstrap.Journal(phase: .copying)
        journal.staging = ".Skilled Transcriber.copy-" + journal.id
        try IdentityBootstrap.write(journal, home.environment)
        try home.put("half.bin", in: home.environment.applicationSupport.appendingPathComponent(journal.staging!))
        try home.put("mine.txt", in: home.environment.applicationSupport.appendingPathComponent("Other App"))
        #expect(isMigrated(home.migrate()))
        #expect(try home.stagingLeftovers().isEmpty)
        #expect(home.text("mine.txt", in: home.environment.applicationSupport.appendingPathComponent("Other App")) == "x")
    }

    @Test("diskFull: too little space stops before the copy starts and names the missing room")
    func diskFull() throws {
        let home = try Home()
        try home.makeLibrary()
        home.environment.availableBytes = { _ in 1_000 }
        guard case .failed(let reason) = home.migrate() else { Issue.record("The copy started without room"); return }
        #expect(reason.contains("free space"))
        #expect(!home.exists(home.current))
        #expect(!home.exists(home.environment.journalURL))
        home.environment.availableBytes = { _ in 10_000_000_000 }
        #expect(isMigrated(home.migrate()))
    }

    // MARK: - Target folder

    @Test("target: leftovers without a person's data are set aside and kept",
          arguments: ["empty folder", "logs only", "empty database with sidecars", "schema without rows"])
    func leftoversAreSetAside(kind: String) throws {
        let home = try Home()
        try home.makeLibrary()
        try home.manager.createDirectory(at: home.current, withIntermediateDirectories: true)
        var writer: OpaquePointer?
        defer { sqlite3_close(writer) }
        switch kind {
        case "logs only": try home.put("dictation-latency.log", "log", in: home.current)
        case "empty database with sidecars":
            writer = try sql(home.database, "PRAGMA journal_mode=WAL; CREATE TABLE t(id INTEGER);", keepOpen: true)
            #expect(home.exists(URL(fileURLWithPath: home.database.path + "-wal")))
        case "schema without rows":
            try DictationStore(databaseURL: home.database).migrateIfNeeded()
            // The store records its own schema steps, so the file holds rows but nothing of a person.
            try #require(value(home.database, "SELECT count(*) FROM local_migrations") != "0")
            try #require(value(home.database, "SELECT count(*) FROM meetings") == "0")
        default: break
        }
        let leftovers = try home.fingerprint(home.current)
        #expect(isMigrated(home.migrate()))
        #expect(value(home.database, "SELECT title FROM meetings") == "Weekly")
        let kept = try #require(try home.manager.contentsOfDirectory(atPath: home.environment.backupRoot.path).first)
        #expect(kept.hasPrefix("Unused library 20"))
        #expect(try home.fingerprint(home.environment.backupRoot.appendingPathComponent(kept)) == leftovers)
    }

    @Test("target: one real row, a setting, a recording or an unreadable database is never replaced",
          arguments: ["row", "config", "recording", "sign-in", "unreadable"])
    func twoLibraries(kind: String) throws {
        let home = try Home()
        try home.makeLibrary()
        switch kind {
        case "row": try sql(home.database, "CREATE TABLE meetings(id INTEGER); INSERT INTO meetings VALUES(9);")
        case "config": try home.put("config.json", "{}", in: home.current)
        case "recording": try home.put("meeting-recordings/n.wav", in: home.current)
        case "sign-in": try home.put("chatgpt-auth.json", in: home.current)
        default: try home.put("transcriber.db", String(repeating: "damage", count: 4000), in: home.current)
        }
        let earlier = try home.fingerprint(), later = try home.fingerprint(home.current)
        switch home.migrate() {
        case .conflict: #expect(kind != "unreadable")
        case .failed: #expect(kind == "unreadable")
        default: Issue.record("The second library was touched")
        }
        #expect(try home.fingerprint() == earlier)
        #expect(try home.fingerprint(home.current) == later)
        #expect(!home.exists(home.environment.backupRoot))
        if kind == "row" {
            let notice = IdentityLaunch.notice(for: .conflict)
            #expect(notice?.buttons == ["Quit", "Use current library"])
            try IdentityBootstrap.keepCurrentLibrary(home.environment)
            home.legacyVault.items = ["chatgpt-auth": Data("tokens".utf8)]
            home.currentDefaults["calendarAccounts.v1"] = Data(#"[{"id":"ms:a@example.com","provider":"microsoft"}]"#.utf8)
            #expect(home.migrate() == .ready)
            #expect(home.currentVault.items.isEmpty, "the person kept the current library, so no earlier sign-in follows")
            #expect(try home.fingerprint() == earlier)
            #expect(try home.fingerprint(home.current) == later)
        }
    }

    @Test("target: every table of a real library counts as a person's data, except the schema record")
    func everyTableCounts() throws {
        let home = try Home()
        let empty = home.root.appendingPathComponent("empty.db")
        try DictationStore(databaseURL: empty).migrateIfNeeded()
        let counts = try IdentityDatabaseCopy.rowCounts(at: empty)
        #expect(counts.count > 10)
        let filled = Set(counts.filter { $0.value > 0 }.keys)
        #expect(!filled.isEmpty)
        #expect(filled.subtracting(IdentityDatabaseCopy.bookkeepingTables) == [])
        #expect(try !IdentityDatabaseCopy.holdsRows(at: empty))
        // A table whose name only looks technical still belongs to the person.
        try sql(empty, "CREATE TABLE note_content(id INTEGER); INSERT INTO note_content VALUES(1);")
        #expect(try IdentityDatabaseCopy.holdsRows(at: empty))
    }

    @Test("missing: a copied library that is gone is reported, and only the person starts a second copy")
    func copiedLibraryIsGone() throws {
        let home = try Home()
        try home.makeLibrary()
        home.legacyVault.items["chatgpt-auth"] = Data("tokens".utf8)
        #expect(isMigrated(home.migrate()))
        home.currentVault.items = [:]
        let away = home.root.appendingPathComponent("away")
        try home.manager.moveItem(at: home.current, to: away)
        // A test run or a tool can make the folder again without a library in it.
        try home.put("dictation-latency.log", "x", in: home.current)
        #expect(home.migrate() == .currentLibraryMissing)
        #expect(home.migrate() == .currentLibraryMissing)
        #expect(IdentityBootstrap.requiresAppLaunch(home.environment))
        #expect(!home.exists(home.database))
        #expect(IdentityLaunch.notice(for: .currentLibraryMissing)?.buttons == ["Quit", "Copy the earlier library again"])
        #expect(IdentityLaunch.step(after: .currentLibraryMissing, choice: 0) == .quit)
        #expect(IdentityLaunch.step(after: .currentLibraryMissing, choice: 1) == .copyAgain)
        try IdentityBootstrap.copyLibraryAgain(home.environment)
        #expect(isMigrated(home.migrate()))
        #expect(value(home.database, "SELECT title FROM meetings") == "Weekly")
        // The person signed out in the meantime, and a second copy does not undo that.
        #expect(home.currentVault.items.isEmpty)
        #expect(home.migrate() == .ready)
        #expect(value(away.appendingPathComponent("transcriber.db"), "SELECT title FROM meetings") == "Weekly")
    }

    @Test("missing: what is left in a folder without a library is set aside for a second copy, never deleted")
    func remainsAreSetAside() throws {
        let home = try Home()
        try home.makeLibrary()
        #expect(isMigrated(home.migrate()))
        try home.manager.moveItem(at: home.current, to: home.root.appendingPathComponent("away"))
        try home.put("Models/kept.bin", "weights", in: home.current)
        #expect(home.migrate() == .currentLibraryMissing)
        try IdentityBootstrap.copyLibraryAgain(home.environment)
        // An interruption forgets neither what the person chose nor where the remains went.
        for (step, later) in [("staged", nil), ("publish", "Models/later.bin"), ("publish", nil)] as [(String, String?)] {
            home.environment.checkpoint = { if $0 == step { throw Interrupted() } }
            guard case .failed = home.migrate() else { Issue.record("The copy did not stop"); return }
            if let later { try home.put(later, "more", in: home.current) }
        }
        home.environment.checkpoint = { _ in }
        guard case .migrated(let summary) = home.migrate() else { Issue.record("The second copy did not run"); return }
        #expect(value(home.database, "SELECT title FROM meetings") == "Weekly")
        #expect(summary.setAside.count == 2)
        for (file, text) in [("kept.bin", "weights"), ("later.bin", "more")] {
            let folder = try #require(summary.setAside.first {
                home.exists(home.environment.backupRoot.appendingPathComponent("\($0)/Models/\(file)"))
            })
            let kept = home.environment.backupRoot.appendingPathComponent("\(folder)/Models/\(file)")
            #expect(try String(contentsOf: kept, encoding: .utf8) == text)
            #expect(IdentityLaunch.notice(for: .migrated(summary))?.message.contains(folder) == true)
        }
        #expect(home.migrate() == .ready)
    }

    @Test("The library notice lists every forgotten permission with its own button")
    func forgottenPermissionsHaveButtons() throws {
        let notice = try #require(IdentityLaunch.notice(for: .migrated(IdentityBootstrap.Summary())))
        #expect(notice.access.map(\.rawValue) == IdentityBootstrap.accessToGrantAgain)
        #expect(notice.access == ForgottenAccess.allCases)
    }

    @Test("A permission button asks while macOS asks, and otherwise opens its place",
          arguments: ForgottenAccess.allCases)
    func forgottenPermissionButton(access: ForgottenAccess) {
        var asked: [ForgottenAccess] = []
        var opened: [URL] = []
        access.grant(stillAsks: { _ in true }, ask: { asked.append($0) }, open: { opened.append($0) })
        access.grant(stillAsks: { _ in false }, ask: { asked.append($0) }, open: { opened.append($0) })
        #expect(asked == [access])
        #expect(opened == [access.destination])
    }

    @Test("missing: a second copy still stops at a library that came back")
    func secondCopyMeetsALibrary() throws {
        let home = try Home()
        try home.makeLibrary()
        #expect(isMigrated(home.migrate()))
        let away = home.root.appendingPathComponent("away")
        try home.manager.moveItem(at: home.current, to: away)
        try IdentityBootstrap.copyLibraryAgain(home.environment)
        try home.manager.moveItem(at: away, to: home.current)
        #expect(home.migrate() == .conflict)
        #expect(value(home.database, "SELECT title FROM meetings") == "Weekly")
    }

    @Test("missing: a folder taken away before the copy was finished is copied again")
    func publishedLibraryIsGone() throws {
        let home = try Home()
        try home.makeLibrary()
        home.environment.checkpoint = { if $0 == "defaults" { throw Interrupted() } }
        guard case .failed = home.migrate() else { Issue.record("The copy did not stop"); return }
        try home.manager.moveItem(at: home.current, to: home.root.appendingPathComponent("away"))
        home.environment.checkpoint = { _ in }
        #expect(isMigrated(home.migrate()))
        #expect(value(home.database, "SELECT title FROM meetings") == "Weekly")
    }

    @Test("board: the copy of an earlier library leaves the removed Board's files and settings behind")
    func boardStaysBehind() throws {
        let home = try Home()
        try home.makeLibrary()
        for name in ["board.json", "board.corrupt.json", "board.corrupt-2.json", "board.corrupt-11.json"] { try home.put(name, "{}") }
        for name in ["board.json.bak", "myboard.json", "board.corrupt-02.json"] { try home.put(name, "{}") }
        home.legacyDefaults = ["board.noteSort": "created", "board.taskSort": "due", "board.cards": true,
                               "dashboard.sidebar.order.v1": "board,meetings,people"]
        #expect(isMigrated(home.migrate()))
        for name in ["board.json", "board.corrupt.json", "board.corrupt-2.json", "board.corrupt-11.json"] {
            #expect(home.text(name) == nil, "\(name) came over")
            #expect(home.manager.fileExists(atPath: home.legacy.appendingPathComponent(name).path), "\(name) left the earlier library")
        }
        for name in ["board.json.bak", "myboard.json", "board.corrupt-02.json"] { #expect(home.text(name) == "{}", "\(name) did not arrive") }
        #expect(!home.currentDefaults.keys.contains { $0.hasPrefix("board.") })
        #expect(home.currentDefaults["dashboard.sidebar.order.v1"] as? String == "board,meetings,people")
    }

    // MARK: - Preferences

    @Test("defaults: preferences travel, a choice already made wins, and the rest stays behind")
    func defaults() throws {
        let home = try Home()
        try home.makeLibrary()
        let sort = Table.tableSortPrefix + "meetings.key"
        home.legacyDefaults = Dictionary(uniqueKeysWithValues: IdentityMigration.unchangedDefaults.map { ($0, "old " + $0) })
        for key in Table.defaultsKeyMap.keys { home.legacyDefaults[key] = true }
        home.legacyDefaults.merge([sort: "date", "calendarAccountWriteConsent.a": true, "featureDiscovery.b": 1]) { $1 }
        let stays = [Table.token + ".icloud.textRecords.token.v1", Table.token + ".sync.bridge.pair.v1", "cksyncengine.private.Zone.state",
                     "microphoneRequested", "NSWindow Frame Main", "failedAttempts",
                     "board.noteSort", "board.taskSort", "board.cards",
                     "myWidgets", "myWidgets.unreadable", "weatherCity", "weatherLookupAllowed"]
        for key in stays { home.legacyDefaults[key] = "stays" }
        home.currentDefaults = ["dashboard.zoom.v1": "new choice"]
        let before = NSDictionary(dictionary: home.legacyDefaults)
        #expect(isMigrated(home.migrate()))
        #expect(home.currentDefaults["dashboard.zoom.v1"] as? String == "new choice")
        for key in IdentityMigration.unchangedDefaults where key != "dashboard.zoom.v1" {
            #expect(home.currentDefaults[key] as? String == "old " + key)
        }
        for key in ["transcriber.privateMode", "TranscriberChatSkillsTipDismissed", "TranscriberUIInspection"] {
            #expect(home.currentDefaults[key] as? Bool == true)
        }
        #expect(home.currentDefaults["transcriber.tableSort.meetings.key"] as? String == "date")
        #expect(home.currentDefaults["calendarAccountWriteConsent.a"] as? Bool == true)
        #expect(!home.currentDefaults.values.contains { $0 as? String == "stays" })
        #expect(!home.currentDefaults.keys.contains { $0.localizedCaseInsensitiveContains(Table.token) })
        #expect(NSDictionary(dictionary: home.legacyDefaults) == before)
    }

    @Test("defaults: stored paths lead to the copy and retired Widgets settings stay behind")
    func storedPathsInPreferences() throws {
        let home = try Home()
        try home.makeLibrary()
        try home.put("sound-1.wav", "chime")
        let old = home.legacy.path, new = home.current.path
        home.legacyDefaults = [
            "customSoundPath": old + "/sound-1.wav", "customSoundName": "Chime",
            "post_install_checker_kept_dmg_paths": ["/Volumes/a.dmg", old + "/b.dmg"],
            "myWidgets": Data("{\"image\":\"\(old)/w.png\"}".utf8),
            "myWidgets.unreadable": Data("unreadable".utf8),
            "weatherCity": "Fixture City", "weatherLookupAllowed": true,
            "overlayThemeLibrary": Data([0xff, 0x00]),
        ]
        #expect(isMigrated(home.migrate()))
        #expect(home.currentDefaults["customSoundPath"] as? String == new + "/sound-1.wav")
        #expect(home.currentDefaults["customSoundName"] as? String == "Chime")
        #expect(home.currentDefaults["post_install_checker_kept_dmg_paths"] as? [String] == ["/Volumes/a.dmg", new + "/b.dmg"])
        for key in ["myWidgets", "myWidgets.unreadable", "weatherCity", "weatherLookupAllowed"] {
            #expect(home.currentDefaults[key] == nil, "\(key) came over")
        }
        #expect(home.currentDefaults["overlayThemeLibrary"] as? Data == Data([0xff, 0x00]))
        #expect(home.text("sound-1.wav", in: home.legacy) == "chime")
    }

    // MARK: - Credentials

    @Test("credentials: sign-ins are copied, a current one wins, and the retired provider stays behind")
    func credentials() throws {
        let home = try Home()
        try home.makeLibrary()
        home.legacyVault.items = ["provider-config": Data("old keys".utf8), "google-calendar-auth": Data("old calendar".utf8), "openrouter-auth": Data("retired".utf8)]
        home.currentVault.items["google-calendar-auth"] = Data("new calendar".utf8)
        home.environment.oldestTokens = { Data("oldest tokens".utf8) }
        let before = home.legacyVault.items
        #expect(isMigrated(home.migrate()))
        #expect(home.currentVault.items == ["provider-config": Data("old keys".utf8), "google-calendar-auth": Data("new calendar".utf8),
                                            "chatgpt-auth": Data("oldest tokens".utf8)])
        #expect(home.legacyVault.items == before)
    }

    /// The account list travels with the preferences, so the sign-ins of its Microsoft calendars have to
    /// come along. They have one vault entry per account, which the fixed list of names never held.
    @Test("credentials: each Microsoft calendar keeps its sign-in, also when the copy was finished earlier")
    func microsoftSignIns() throws {
        let home = try Home()
        try home.makeLibrary()
        let accounts = Data(#"[{"id":"ms:a@example.com","email":"a@example.com","provider":"microsoft","isEnabled":true},{"id":"b@example.com","email":"b@example.com","provider":"google","isEnabled":true}]"#.utf8)
        let name = "microsoft-calendar-auth.ms:a@example.com"
        home.legacyVault.items = [name: Data("tokens".utf8), "microsoft-calendar-auth.ms:gone@example.com": Data("old".utf8)]
        // A copy that an earlier build finished: no Microsoft sign-in is in its record.
        #expect(isMigrated(home.migrate()))
        #expect(home.currentVault.items.isEmpty)
        home.currentDefaults["calendarAccounts.v1"] = accounts
        #expect(home.migrate() == .ready)
        #expect(home.currentVault.items == [name: Data("tokens".utf8)], "an account that is no longer connected stays behind")
        // Signed out later, and no launch brings it back.
        home.currentVault.items = [:]
        #expect(home.migrate() == .ready)
        #expect(home.currentVault.items.isEmpty)

        let fresh = try Home()
        try fresh.makeLibrary()
        fresh.legacyDefaults = ["calendarAccounts.v1": accounts]
        fresh.legacyVault.items = [name: Data("tokens".utf8)]
        #expect(isMigrated(fresh.migrate()))
        #expect(fresh.currentVault.items[name] == Data("tokens".utf8))
    }

    @Test("keychainAcl: a locked item is reported and asked for once, and a sign-out is never undone")
    func keychainAccess() throws {
        let home = try Home()
        try home.makeLibrary()
        home.legacyVault.items = ["provider-config": Data("keys".utf8), "chatgpt-auth": Data("tokens".utf8)]
        home.legacyVault.denied = ["provider-config", "chatgpt-auth"]
        guard case .migrated(let summary) = home.migrate() else { Issue.record("A locked sign-in blocked the library"); return }
        #expect(summary.lockedAccounts == ["chatgpt-auth", "provider-config"])
        #expect(IdentityBootstrap.accountsToAskFor(home.environment) == ["chatgpt-auth", "provider-config"])
        IdentityBootstrap.noteCredentialRemoved("chatgpt-auth", service: "", home.environment)
        #expect(IdentityBootstrap.copyLockedCredentials(allowed: false, home.environment) == ["provider-config"])
        #expect(IdentityBootstrap.accountsToAskFor(home.environment).isEmpty)
        // Unlocked later: a normal launch picks it up without a question.
        home.legacyVault.denied = []
        #expect(home.migrate() == .ready)
        #expect(home.currentVault.items == ["provider-config": Data("keys".utf8)])
    }

    // Guards the Microsoft sign-ins of a copy that an earlier build finished. The one question of that
    // installation was already answered, so the locked item was never asked for and never copied.
    @Test("keychainAcl: a kind of sign-in that a later build adds is asked for once, and an answered one never again",
          arguments: [true, false])
    func keychainAccessForLaterKinds(allowed: Bool) throws {
        let home = try Home()
        try home.makeLibrary()
        let name = "microsoft-calendar-auth.ms:a@example.com"
        home.legacyVault.items = ["provider-config": Data("keys".utf8), name: Data("tokens".utf8)]
        home.legacyVault.denied = ["provider-config", name]
        // macOS opens an item only when its prompt may come up.
        let prompted = MemoryVault()
        prompted.items = home.legacyVault.items
        home.environment.legacyVault = { [closed = home.legacyVault] allowsPrompt in allowsPrompt ? prompted : closed }
        #expect(isMigrated(home.migrate()))
        IdentityBootstrap.copyLockedCredentials(allowed: false, home.environment)
        // The record as that build left it: it asked, and it knew nothing of single accounts.
        var journal = try #require(try IdentityBootstrap.readJournal(home.environment))
        journal.askedAccounts = nil
        try IdentityBootstrap.write(journal, home.environment)
        #expect(journal.askedForKeychain && IdentityBootstrap.accountsToAskFor(home.environment).isEmpty)

        home.currentDefaults["calendarAccounts.v1"] = Data(#"[{"id":"ms:a@example.com","email":"a@example.com","provider":"microsoft","isEnabled":true}]"#.utf8)
        #expect(home.migrate() == .ready)
        #expect(IdentityBootstrap.accountsToAskFor(home.environment) == [name], "the answered sign-in is not asked for again")
        let locked = IdentityBootstrap.copyLockedCredentials(allowed: allowed, home.environment)
        #expect(locked == (allowed ? ["provider-config"] : [name, "provider-config"]))
        #expect(home.currentVault.items == (allowed ? [name: Data("tokens".utf8)] : [:]))
        #expect(home.migrate() == .ready)
        #expect(IdentityBootstrap.accountsToAskFor(home.environment).isEmpty)
    }

    // MARK: - Access and rollback

    @Test("permissions: the app names what macOS asks again, no socket is copied, and a long path is explained")
    func permissions() throws {
        let home = try Home()
        try home.put("config.json", "{}")
        let descriptor = socket(AF_UNIX, SOCK_STREAM, 0)
        defer { close(descriptor) }
        // A socket path has a length limit, so it is bound from inside its folder.
        let name = "c.sock"
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let short = "/tmp/i-\(getpid())-\(name)"
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: Array(short.utf8)) }
        _ = withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(descriptor, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
        try home.manager.moveItem(atPath: short, toPath: home.legacy.appendingPathComponent(name).path)
        let outcome = home.migrate()
        #expect(isMigrated(outcome))
        #expect(!home.exists(home.current.appendingPathComponent(name)))
        let notice = try #require(IdentityLaunch.notice(for: outcome))
        for surface in ["Microphone", "Accessibility", "Screen Recording", "Calendars", "Contacts", "Automation", "opening at login", "input source", "Shortcuts"] {
            #expect(notice.access.contains { $0.rawValue.contains(surface) })
        }
        #expect(CotypistSocketServer.pathProblem("/Users/a/Library/Application Support/Skilled Transcriber/cotypist.sock") == nil)
        #expect(CotypistSocketServer.pathProblem("/Users/" + String(repeating: "a", count: 60) + "/Library/Application Support/Skilled Transcriber/cotypist.sock")?.contains("shorter home folder") == true)
    }

    @Test("rollback: the earlier library still opens after new work, and that work is kept apart")
    func rollback() throws {
        let home = try Home()
        try home.makeLibrary()
        home.legacyDefaults = ["dashboard.zoom.v1": 1.0]
        let before = try home.fingerprint()
        #expect(isMigrated(home.migrate()))
        try sql(home.database, "INSERT INTO meetings VALUES(2,'After the copy',NULL);")
        #expect(try home.fingerprint() == before)
        #expect(value(home.legacyDatabase, "SELECT count(*) FROM meetings") == "1")
        #expect(value(home.legacyDatabase, "SELECT saved_recording_path FROM meetings") == home.legacy.path + "/meeting-recordings/a.wav")
        #expect(home.legacyDefaults["dashboard.zoom.v1"] as? Double == 1.0)
        #expect(value(home.database, "SELECT count(*) FROM meetings") == "2")
    }

    @Test("rollback: a restored home folder is no use of the earlier version")
    func restoredHomeFolder() throws {
        let home = try Home()
        try home.makeLibrary()
        #expect(isMigrated(home.migrate()))
        // A restore writes every file anew and may give it another time.
        let bytes = try Data(contentsOf: home.legacyDatabase)
        try home.manager.removeItem(at: home.legacyDatabase)
        try bytes.write(to: home.legacyDatabase)
        try home.manager.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_000_000)], ofItemAtPath: home.legacyDatabase.path)
        #expect(home.migrate() == .ready)
        // The file is known from now on, and a real change is still reported.
        #expect(try IdentityBootstrap.readJournal(home.environment)?.sourceStamp == IdentityMigration.databaseStamp(home.legacy))
        try sql(home.legacyDatabase, "UPDATE meetings SET title='Renamed after going back';")
        #expect(home.migrate() == .earlierLibraryUsed)
    }

    @Test("rollback: a log that SQLite folds into the earlier database is no use of the earlier version")
    func foldedLog() throws {
        let home = try Home()
        try home.makeLibrary()
        let open = try sql(home.legacyDatabase, "PRAGMA journal_mode=WAL; PRAGMA wal_autocheckpoint=0; INSERT INTO meetings VALUES(7,'In the log',NULL);", keepOpen: true)
        #expect(isMigrated(home.migrate()))
        let before = IdentityMigration.databaseStamp(home.legacy)
        sqlite3_close(open)
        #expect(IdentityMigration.databaseStamp(home.legacy) != before)
        #expect(home.migrate() == .ready)
        #expect(value(home.database, "SELECT title FROM meetings WHERE id=7") == "In the log")
    }

    @Test("rollback: later use of the earlier version is reported once per use, and its library is left alone")
    func laterUseOfTheEarlierVersion() throws {
        let home = try Home()
        try home.makeLibrary()
        #expect(isMigrated(home.migrate()))
        #expect(home.migrate() == .ready)
        try sql(home.legacyDatabase, "INSERT INTO meetings VALUES(2,'Recorded after going back',NULL);")
        let after = try home.fingerprint()
        #expect(home.migrate() == .earlierLibraryUsed)
        #expect(IdentityLaunch.notice(for: .earlierLibraryUsed)?.message.contains("only in its own library") == true)
        #expect(IdentityLaunch.step(after: .earlierLibraryUsed, choice: 0) == .acknowledge)
        // A crash before the person answered does not lose the message.
        #expect(home.migrate() == .earlierLibraryUsed)
        try IdentityBootstrap.acknowledgeEarlierUse(home.environment)
        #expect(home.migrate() == .ready)
        #expect(value(home.database, "SELECT count(*) FROM meetings") == "1")
        #expect(try home.fingerprint() == after)
        // Removing the earlier library is the person's own step and raises no question.
        try home.manager.removeItem(at: home.legacy)
        #expect(home.migrate() == .ready)
    }

    // MARK: - Stored values

    @Test("storedPaths: a path into the library follows every renamed part of it")
    func storedPathsFollowRenames() throws {
        let home = try Home()
        try home.makeLibrary()
        let old = home.legacy.path, new = home.current.path
        try home.put("meeting-recordings/a.wav.recovery.json",
                     String(decoding: JSONEncoder().encode(["databasePath": home.legacyDatabase.path]), as: UTF8.self))
        try home.put("meeting-recordings/\(Table.token)-call.wav", "call")
        try sql(home.legacyDatabase, "INSERT INTO meetings VALUES(2,'Call','\(old)/meeting-recordings/\(Table.token)-call.wav');")
        try home.put("notes.json", "{\"a\":\"\(old)/\(Table.databaseName)\",\"b\":\"see \(old)/x\",\"c\":\"\(old)\",\"d\":\"\(old)-other/x\",\"e\":\"\(old)/say \\\"hi\\\".txt\"}")
        #expect(isMigrated(home.migrate()))
        let reference = try JSONDecoder().decode([String: String].self, from: Data(try #require(home.text("meeting-recordings/a.wav.recovery.json")).utf8))
        #expect(reference["databasePath"] == home.database.path)
        let call = try #require(value(home.database, "SELECT saved_recording_path FROM meetings WHERE id=2"))
        #expect(try String(contentsOfFile: call, encoding: .utf8) == "call")
        #expect(home.text("notes.json") == "{\"a\":\"\(new)/transcriber.db\",\"b\":\"see \(old)/x\",\"c\":\"\(new)\",\"d\":\"\(old)-other/x\",\"e\":\"\(new)/say \\\"hi\\\".txt\"}")
    }

    @Test("storedPaths: a long record inside a folder is rewritten like a short one")
    func largeRecords() throws {
        let home = try Home()
        try home.makeLibrary()
        try home.put("meeting-splits/1.json", "{\"path\":\"\(home.legacy.path)/a.wav\",\"text\":\"\(String(repeating: "word ", count: 1_100_000))\"}")
        #expect(isMigrated(home.migrate()))
        #expect(home.text("meeting-splits/1.json")?.hasPrefix("{\"path\":\"\(home.current.path)/a.wav\"") == true)
    }

    @Test("legacyValues: every stored value class gets its current name", arguments: [
        "skill", "catalog version", "setting tools", "trace kind", "cleanup model", "milestone", "template format", "menu icon",
    ])
    func legacyValues(kind: String) throws {
        let rewrite = IdentityRewrite(from: URL(fileURLWithPath: "/a"), to: URL(fileURLWithPath: "/b"), modelRoots: [])
        let groups: [String: [String]] = [
            "skill": ["transcriber-history"], "catalog version": ["transcriber-cua-tools-v1"],
            "setting tools": ["inspect_transcriber_setting", "set_transcriber_setting", "configure_transcriber_setting"],
            "trace kind": ["transcriber_settings"], "cleanup model": ["transcriber-cleanup-v2-gemma-v12"],
            "milestone": ["tweet_about_transcriber"], "template format": ["transcriber-templates"],
        ]
        if kind == "menu icon" {
            let text = rewrite.rewrite(#"{"menu_bar_icon" : "\#(Table.token)","note":"\#(Table.token)"}"#)
            #expect(text == #"{"menu_bar_icon" : "transcriber","note":"\#(Table.token)"}"#)
            return
        }
        for current in try #require(groups[kind]) {
            let stored = Table.valueMap.filter { $0.value == current }.keys
            #expect(!stored.isEmpty)
            for old in stored {
                #expect(rewrite.rewrite(#"{"a":["\#(old)"],"b":"about \#(old)"}"#) == #"{"a":["\#(current)"],"b":"about \#(old)"}"#)
            }
        }
    }

    @Test("legacyValues: a stored cleanup choice of an earlier library resolves to a model the app has", arguments: [true, false])
    func retiredCleanupChoices(enabled: Bool) throws {
        let gemma = Gemma4LiteRTModel.transcriberCleanupV2.repoID
        let gemmaIDs = Table.valueMap.filter { $0.value == gemma }.keys.sorted()
        #expect(gemmaIDs.count == 2)
        for old in gemmaIDs {
            let home = try Home()
            try home.makeLibrary()
            try home.put("config.json", #"{"post_processor_backend":"gemma4-litert","post_processor_gemma_model":"\#(old)","enable_post_processor":\#(enabled)}"#)
            #expect(isMigrated(home.migrate()))
            let config = try JSONDecoder().decode(AppConfig.self, from: Data(home.text("config.json")!.utf8))
            #expect(config.postProcessorGemmaModel == gemma)
            #expect(config.postProcessorBackend == TranscriptCleanupBackendOption.gemma4LiteRT.backend)
            #expect(config.enablePostProcessor == enabled)
        }
        let home = try Home()
        try home.makeLibrary()
        try home.put("config.json", #"{"post_processor_backend":"local","active_post_processor_id":"lfm25-cleanup-v12","enable_post_processor":\#(enabled)}"#)
        #expect(isMigrated(home.migrate()))
        let config = try JSONDecoder().decode(AppConfig.self, from: Data(home.text("config.json")!.utf8))
        #expect(PostProcessorOption.all.contains { $0.id == config.activePostProcessorId })
        #expect(config.activePostProcessorId == PostProcessorOption.finetunedV4.id)
        #expect(config.enablePostProcessor == enabled)
    }

    @Test("legacyValues: old citations and template files still read")
    func legacyReads() throws {
        #expect(MeetingChatView.isCitation(try #require(URL(string: Table.citationScheme + "://source/1"))))
        #expect(MeetingChatView.isCitation(try #require(URL(string: "transcriber-citation://source/1"))))
        #expect(!MeetingChatView.isCitation(try #require(URL(string: "https://example.com"))))
    }

    @Test("modelSelections: cleared models map to the mirror and blocked ones keep their publisher")
    func modelSelections() throws {
        let home = try Home()
        try home.makeLibrary()
        let map = Table.modelIDMap
        #expect(map.count > 20)
        let blocked = [ModelSourceTable.medASR, ModelSourceTable.cohereTranscribe, ModelSourceTable.bodhanCore, ModelSourceTable.lfm25CleanupGGUF]
        for key in ["stt_model", "meeting_transcription_model", "quil_model", "post_processor_gemma_model"] {
            for (old, current) in map {
                try home.put("config.json", "{\"\(key)\":\"\(old)\"}")
                let rewrite = IdentityRewrite(from: home.legacy, to: home.current, modelRoots: [])
                #expect(rewrite.rewrite(home.text("config.json", in: home.legacy)!) == "{\"\(key)\":\"\(current)\"}")
            }
        }
        for id in blocked {
            #expect(Table.currentModelID(id) == id)
            #expect(!ModelSourceTable.isMirrored(id))
            #expect(map[Table.modelOwners[1] + id.split(separator: "/")[1]] == id)
        }
        for id in [ModelSourceTable.phonon25, ModelSourceTable.qwen3PostprocV2, ModelSourceTable.qwen08Cotypist] {
            #expect(map.values.contains(id))
        }
    }

    @Test("modelsScratch: downloaded models, their records and the shared markers are reused without a download")
    func modelsAndScratch() throws {
        let home = try Home()
        try home.makeLibrary()
        let (source, destination) = home.environment.modelRoots[0]
        let marker = "." + Table.token + "-managed-model-complete.json"
        let state = "." + Table.token + "-download-state.json"
        let old = Table.modelOwners[0] + "phonon-2.5-coreml"
        try home.put("phonon/model.bin", "weights", in: source)
        try home.put("phonon/" + marker, "{\"modelID\":\"\(old)\"}", in: source)
        try home.put("half/" + state, "{\"modelID\":\"\(old)\",\"resume\":12}", in: source)
        try home.put(".locks/a.lock", in: source)
        try home.put(".m.\(Table.token)-mirror-fallback-1/x", in: source)
        try home.put("taken/model.bin", "old", in: source)
        try home.put("taken/model.bin", "current", in: destination)
        try home.manager.createDirectory(at: destination.appendingPathComponent("phonon/empty"), withIntermediateDirectories: true)
        let shared = home.environment.sharedMarkerRoots[0]
        try home.put("parakeet/" + marker, "{\"modelID\":\"\(old)\"}", in: shared)
        try home.put("parakeet/model.bin", "shared", in: shared)
        let oauth = home.environment.fileCopies[0]
        try home.put(oauth.source.lastPathComponent, "{}", in: oauth.source.deletingLastPathComponent())
        try home.manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: oauth.source.path)
        let before = try home.fingerprint(source)
        #expect(isMigrated(home.migrate()))
        #expect(home.text("phonon/model.bin", in: destination) == "weights")
        #expect(home.text("phonon/.transcriber-managed-model-complete.json", in: destination) == "{\"modelID\":\"\(ModelSourceTable.phonon25)\"}")
        #expect(home.text("half/.transcriber-download-state.json", in: destination) == "{\"modelID\":\"\(ModelSourceTable.phonon25)\",\"resume\":12}")
        #expect(home.text("taken/model.bin", in: destination) == "current")
        #expect(try home.manager.contentsOfDirectory(atPath: destination.path).sorted() == ["half", "phonon", "taken"])
        #expect(home.text("parakeet/" + marker, in: shared) == "{\"modelID\":\"\(old)\"}")
        #expect(home.text("parakeet/.transcriber-managed-model-complete.json", in: shared) == "{\"modelID\":\"\(ModelSourceTable.phonon25)\"}")
        #expect(try home.manager.attributesOfItem(atPath: oauth.destination.path)[.posixPermissions] as? Int == 0o600)
        #expect(try home.fingerprint(source) == before)
    }

    @Test("modelsScratch: the retired cleanup model stays with the earlier library, recognized by its own record")
    func retiredModelIsNotCopied() throws {
        let home = try Home()
        try home.makeLibrary()
        let (source, destination) = home.environment.modelRoots[0]
        let record = "." + Table.token + "-cleanup-release.json"
        let folder = RetiredFeatureCleanup.retiredModelFolder
        try home.put(folder + "/model.gguf", "weights", in: source)
        try home.put(folder + "/" + record, "{\"repo\":\"\(ModelSourceTable.lfm25CleanupGGUF)\"}", in: source)
        try home.put("postproc-qwen35-2b-cleanup-v12/model.safetensors", "weights", in: source)
        let before = try home.fingerprint(source)
        #expect(isMigrated(home.migrate()))
        #expect(try home.manager.contentsOfDirectory(atPath: destination.path) == ["postproc-qwen35-2b-cleanup-v12"])
        #expect(try home.fingerprint(source) == before)
    }

    @Test("modelsScratch: a group that already holds one model still gets the others")
    func modelGroups() throws {
        let home = try Home()
        try home.makeLibrary()
        let (source, destination) = home.environment.modelRoots[0]
        for path in ["mlx-speech/one/w.bin", "mlx-speech/two/w.bin", "mlx-speech/tool.metallib", "mlx-evaluation/r1/w.bin",
                     "mlx-evaluation/r2/w.bin", "typeahead/base/r1/w.bin", "typeahead/base/r2/w.bin", "typeahead/big/r1/w.bin"] {
            try home.put(path, "old", in: source)
        }
        for path in ["mlx-speech/one/w.bin", "mlx-evaluation/r1/w.bin", "typeahead/base/r1/w.bin"] { try home.put(path, "current", in: destination) }
        try home.put("single/w.bin", "old", in: source)
        try home.put("single/extra.bin", "old", in: source)
        try home.put("single/w.bin", "current", in: destination)
        #expect(isMigrated(home.migrate()))
        for path in ["mlx-speech/one/w.bin", "mlx-evaluation/r1/w.bin", "typeahead/base/r1/w.bin", "single/w.bin"] {
            #expect(home.text(path, in: destination) == "current")
        }
        for path in ["mlx-speech/two/w.bin", "mlx-speech/tool.metallib", "mlx-evaluation/r2/w.bin", "typeahead/base/r2/w.bin", "typeahead/big/r1/w.bin"] {
            #expect(home.text(path, in: destination) == "old", "\(path) is missing")
        }
        // Files of two different downloads are never mixed in one model.
        #expect(home.text("single/extra.bin", in: destination) == nil)
    }

    @Test("modelsScratch: one model that fails holds nothing else back, is named and is tried a few times")
    func oneFailingModel() throws {
        let home = try Home()
        try home.makeLibrary()
        let (source, destination) = home.environment.modelRoots[0]
        try home.put("a-model/w.bin", "a", in: source)
        try home.put("b-model/w.bin", "b", in: source)
        let oauth = home.environment.fileCopies[0]
        try home.put(oauth.source.lastPathComponent, "{}", in: oauth.source.deletingLastPathComponent())
        let locked = source.appendingPathComponent("a-model/w.bin").path
        try home.manager.setAttributes([.posixPermissions: 0], ofItemAtPath: locked)
        // Copying by sharing blocks needs no read access, so a folder without access is used as well.
        try home.manager.setAttributes([.posixPermissions: 0], ofItemAtPath: source.appendingPathComponent("a-model").path)
        defer { try? home.manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: source.appendingPathComponent("a-model").path) }
        let outcome = home.migrate()
        guard case .migrated(let summary) = outcome else { Issue.record("\(outcome)"); return }
        #expect(summary.failedModels == ["a-model"])
        #expect(IdentityLaunch.notice(for: outcome)?.message.contains("a-model") == true)
        #expect(home.text("b-model/w.bin", in: destination) == "b")
        #expect(home.text(oauth.destination.lastPathComponent, in: oauth.destination.deletingLastPathComponent()) == "{}")
        // A retry shows its progress window, and it ends after a few launches.
        for _ in 1..<IdentityMigration.modelAttempts {
            #expect(IdentityBootstrap.copiesFiles(home.environment))
            #expect(!IdentityBootstrap.hasLibraryToCopy(home.environment))
            #expect(home.migrate() == .ready)
        }
        #expect(!IdentityBootstrap.copiesFiles(home.environment))
    }

    @Test("journal: a record of an earlier build of this copy still reads")
    func olderJournal() throws {
        let home = try Home()
        try home.makeLibrary()
        #expect(isMigrated(home.migrate()))
        var record = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: home.environment.journalURL)) as? [String: Any])
        for key in ["modelAttempts", "leftBehind", "sourceStamp"] { record[key] = nil }
        try JSONSerialization.data(withJSONObject: record).write(to: home.environment.journalURL)
        try sql(home.legacyDatabase, "INSERT INTO meetings VALUES(2,'Later',NULL);")
        #expect(home.migrate() == .ready)
    }

    // MARK: - Resolver

    @Test("resolver: the copy of a test process starts from its own temporary folders")
    func testHostUsesItsOwnFolders() {
        let home = String(cString: getpwuid(getuid()).pointee.pw_dir) + "/"
        let live = IdentityBootstrap.Environment.live()
        for url in [live.legacyRoot, live.currentRoot, live.backupRoot, live.journalFolder, live.modelRoots[0].source, live.modelRoots[0].destination, live.fileCopies[0].destination] {
            #expect(!url.path.hasPrefix(home), "\(url.path) belongs to the person")
        }
        #expect(live.legacyDefaults().isEmpty)
    }
}
