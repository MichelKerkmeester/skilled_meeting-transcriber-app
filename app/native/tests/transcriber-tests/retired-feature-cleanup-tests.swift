// ───────────────────────────────────────────────────────────────
// MODULE: Retired Feature Cleanup Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
@testable import TranscriberCore

@Suite("Retired feature cleanup")
struct RetiredFeatureCleanupTests {
    private func temporaryRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("retired-cleanup-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private func tableNames(in databaseURL: URL) throws -> Set<String> {
        var db: OpaquePointer?
        guard sqlite3_open(databaseURL.path, &db) == SQLITE_OK else { throw CocoaError(.fileReadUnknown) }
        defer { sqlite3_close(db) }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT name FROM sqlite_master WHERE type IN ('table','index') AND name NOT LIKE 'sqlite_%'", -1, &statement, nil) == SQLITE_OK else {
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_finalize(statement) }
        var names = Set<String>()
        while sqlite3_step(statement) == SQLITE_ROW {
            names.insert(String(cString: sqlite3_column_text(statement, 0)))
        }
        return names
    }

    private func createRemovedSchema(databaseURL: URL) throws {
        var db: OpaquePointer?
        guard sqlite3_open(databaseURL.path, &db) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
        defer { sqlite3_close(db) }
        func exec(_ sql: String) throws {
            guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
                throw NSError(domain: "RetiredFeatureCleanupTests", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))])
            }
        }
        try exec("CREATE TABLE meetings(id INTEGER PRIMARY KEY, title TEXT); INSERT INTO meetings VALUES(1, 'Keep me');")
        try exec("CREATE TABLE meeting_video_clips(id TEXT PRIMARY KEY, meeting_id INTEGER);")
        for (index, table) in RetiredFeatureCleanup.tableNames.enumerated() {
            try exec("CREATE TABLE \"\(table)\"(id TEXT PRIMARY KEY, body TEXT);")
            try exec("CREATE INDEX \"\(table)_fixture_index\" ON \"\(table)\"(id);")
            try exec("INSERT INTO \"\(table)\" VALUES('row-\(index)', 'retired');")
        }
    }

    @Test("the first launch purges both retired folders and every removed table while other data survives")
    func firstLaunchPurgeAndSecondRunNoOp() throws {
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let support = root.appendingPathComponent("support")
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let folders = RetiredFeatureCleanup.folderNames
        #expect(folders.count == 2)
        for folder in folders {
            let url = support.appendingPathComponent(folder, isDirectory: true).appendingPathComponent("nested", isDirectory: true)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            try Data([1, 2, 3]).write(to: url.appendingPathComponent("data.bin"))
        }
        let sibling = support.appendingPathComponent("meeting-recordings", isDirectory: true)
        try FileManager.default.createDirectory(at: sibling, withIntermediateDirectories: true)
        let siblingFile = sibling.appendingPathComponent("keep.wav")
        try Data([9, 9]).write(to: siblingFile)
        let databaseURL = support.appendingPathComponent("transcriber.db")
        try createRemovedSchema(databaseURL: databaseURL)
        let suite = "retired-cleanup-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var log: [String] = []

        let report = RetiredFeatureCleanup.run(supportDirectory: support, databaseURL: databaseURL,
                                               defaults: defaults, log: { log.append($0) })

        #expect(report.didRun && report.completed && report.failures.isEmpty)
        #expect(Set(report.removedFolders) == Set(folders))
        #expect(Set(report.removedTables) == Set(RetiredFeatureCleanup.tableNames))
        for folder in folders {
            #expect(!FileManager.default.fileExists(atPath: support.appendingPathComponent(folder).path))
        }
        #expect(FileManager.default.fileExists(atPath: siblingFile.path))
        #expect(try Data(contentsOf: siblingFile) == Data([9, 9]))
        let remaining = try tableNames(in: databaseURL)
        #expect(remaining.contains("meetings"))
        #expect(remaining.contains("meeting_video_clips"))
        for table in RetiredFeatureCleanup.tableNames {
            #expect(!remaining.contains(table))
            #expect(!remaining.contains("\(table)_fixture_index"))
        }
        #expect(log.count == folders.count + RetiredFeatureCleanup.tableNames.count)
        #expect(defaults.bool(forKey: RetiredFeatureCleanup.completionKey))

        log.removeAll()
        let second = RetiredFeatureCleanup.run(supportDirectory: support, databaseURL: databaseURL,
                                               defaults: defaults, log: { log.append($0) })
        #expect(!second.didRun && second.completed)
        #expect(second.removedFolders.isEmpty && second.removedTables.isEmpty && second.failures.isEmpty)
        #expect(log.isEmpty)
        #expect(FileManager.default.fileExists(atPath: siblingFile.path))
        #expect(try tableNames(in: databaseURL) == remaining)
    }

    private func makeModel(_ root: URL, _ name: String, repo: String?) throws -> URL {
        let folder = root.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("weights".utf8).write(to: folder.appendingPathComponent("model.bin"))
        if let repo {
            try Data("{\"slot\":\"x\",\"repo\":\"\(repo)\"}".utf8)
                .write(to: folder.appendingPathComponent(".transcriber-cleanup-release.json"))
        }
        return folder
    }

    @Test("the first launch deletes the retired cleanup model once, and every other model stays")
    func retiredModelIsDeleted() throws {
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let suite = "retired-model-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        // An installation that finished the earlier pass still gets this one.
        defaults.set(true, forKey: RetiredFeatureCleanup.completionKey)
        let name = RetiredFeatureCleanup.retiredModelFolder
        let retired = try makeModel(root, name, repo: ModelSourceTable.lfm25CleanupGGUF)
        let kept = [
            try makeModel(root, "postproc-qwen35-2b-cleanup-v12", repo: ModelSourceTable.qwen2BCleanupV14MLX),
            // The right repository in another folder is not the app's own download.
            try makeModel(root, "my-models", repo: ModelSourceTable.lfm25CleanupGGUF),
            try makeModel(root, "transcriber-cleanup-v2-gemma-v12", repo: nil),
            try makeModel(root, "mlx-evaluation", repo: nil),
        ]
        let report = RetiredFeatureCleanup.removeRetiredModel(in: root, defaults: defaults, log: { _ in })
        #expect(report.didRun && report.completed && report.failures.isEmpty)
        #expect(report.removedFolders == [name])
        #expect(!FileManager.default.fileExists(atPath: retired.path))
        for folder in kept { #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("model.bin").path)) }

        let later = try makeModel(root, name, repo: ModelSourceTable.lfm25CleanupGGUF)
        #expect(!RetiredFeatureCleanup.removeRetiredModel(in: root, defaults: defaults, log: { _ in }).didRun)
        #expect(FileManager.default.fileExists(atPath: later.path))
    }

    @Test("a delete of the retired model that was cut off is finished at the next launch")
    func cutOffDeleteIsFinished() throws {
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let suite = "retired-model-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        // The record file went first, the large file is still there.
        let leaving = try makeModel(root, RetiredFeatureCleanup.retiredModelFolder + ".removing", repo: nil)
        let report = RetiredFeatureCleanup.removeRetiredModel(in: root, defaults: defaults, log: { _ in })
        #expect(report.completed && report.failures.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: leaving.path))
    }

    @Test("a folder that does not prove it holds the retired model is left alone")
    func unprovenModelStays() throws {
        for repo in [nil, "someone/else", ModelSourceTable.lfm25CleanupMLX] as [String?] {
            let root = try temporaryRoot()
            defer { try? FileManager.default.removeItem(at: root) }
            let suite = "retired-model-\(UUID().uuidString)"
            let defaults = try #require(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            let folder = try makeModel(root, RetiredFeatureCleanup.retiredModelFolder, repo: repo)
            #expect(RetiredFeatureCleanup.removeRetiredModel(in: root, defaults: defaults, log: { _ in }).removedFolders.isEmpty)
            #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("model.bin").path))
        }
        // A link at that place points at files of the person's own.
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let target = try makeModel(root, "elsewhere", repo: ModelSourceTable.lfm25CleanupGGUF)
        let link = root.appendingPathComponent(RetiredFeatureCleanup.retiredModelFolder)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)
        #expect(!RetiredFeatureCleanup.holdsRetiredModel(link))
    }

    @Test("a test run never looks in the person's model folder")
    func modelFolderOfATestRun() {
        #expect(RetiredFeatureCleanup.modelsRoot.path.hasPrefix(FileManager.default.temporaryDirectory.path))
    }

    // MARK: - Board

    private func boardDefaults() throws -> (UserDefaults, String) {
        let suite = "retired-board-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: suite)), suite)
    }

    private func put(_ name: String, in folder: URL) throws {
        try Data(name.utf8).write(to: folder.appendingPathComponent(name))
    }

    private func names(in folder: URL) throws -> Set<String> {
        Set(try FileManager.default.contentsOfDirectory(atPath: folder.path))
    }

    @Test("the first launch deletes exactly the Board's files and settings and nothing beside them")
    func boardIsDeleted() throws {
        let support = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: support) }
        let (defaults, suite) = try boardDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        // An installation that finished the earlier passes still gets this one.
        defaults.set(true, forKey: RetiredFeatureCleanup.completionKey)
        defaults.set(true, forKey: RetiredFeatureCleanup.modelCompletionKey)

        let gone: Set = ["board.json", "board.corrupt.json", "board.corrupt-2.json", "board.corrupt-3.json", "board.corrupt-10.json"]
        let stays: Set = ["board.json.bak", "myboard.json", "board.corrupt-1.json", "board.corrupt-02.json", "board.corrupt-x.json",
                          "board.corrupt-.json", "board.corrupt-2.json.txt", "board.corrupt-2-3.json", "board.corrupted.json", "board",
                          "board-sample.json", "transcriber.db", "config.json", "transcriber-templates.json"]
        for name in gone.union(stays) { try put(name, in: support) }
        // The same name deeper down is another file.
        let nested = support.appendingPathComponent("meeting-recordings", isDirectory: true)
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        try put("board.json", in: nested)
        // Settings of the Board, and settings whose names only look alike.
        for key in RetiredFeatureCleanup.boardPreferenceKeys { defaults.set("old", forKey: key) }
        #expect(RetiredFeatureCleanup.boardPreferenceKeys == ["board.noteSort", "board.taskSort", "board.cards"])
        let order = "board,meetings,people"
        defaults.set(order, forKey: "dashboard.sidebar.order.v1")
        defaults.set(Data([0xff, 0x00]), forKey: "overlayThemeLibrary")

        var log: [String] = []
        let report = RetiredFeatureCleanup.removeBoard(in: support, defaults: defaults, log: { log.append($0) })
        #expect(report.didRun && report.completed && report.failures.isEmpty)
        #expect(Set(report.removedFiles) == gone)
        #expect(log.count == gone.count)
        #expect(try names(in: support) == stays.union(["meeting-recordings"]))
        for name in stays { #expect(try Data(contentsOf: support.appendingPathComponent(name)) == Data(name.utf8)) }
        #expect(try names(in: nested) == ["board.json"])
        for key in RetiredFeatureCleanup.boardPreferenceKeys { #expect(defaults.object(forKey: key) == nil, "\(key) stayed") }
        #expect(defaults.string(forKey: "dashboard.sidebar.order.v1") == order)
        #expect(defaults.data(forKey: "overlayThemeLibrary") == Data([0xff, 0x00]))

        // Once: a file of that name put there later belongs to the person.
        try put("board.json", in: support)
        let second = RetiredFeatureCleanup.removeBoard(in: support, defaults: defaults, log: { log.append($0) })
        #expect(!second.didRun && second.completed && second.removedFiles.isEmpty)
        #expect(log.count == gone.count)
        #expect(FileManager.default.fileExists(atPath: support.appendingPathComponent("board.json").path))
    }

    @Test("the purge deletes no folder, no link and nothing a link leads to")
    func boardPurgeFollowsNoLink() throws {
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let elsewhere = root.appendingPathComponent("elsewhere", isDirectory: true)
        let support = root.appendingPathComponent("support", isDirectory: true)
        for folder in [elsewhere, support, support.appendingPathComponent("board.corrupt.json", isDirectory: true)] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        try put("board.json", in: elsewhere)
        try put("board.corrupt-2.json", in: support)
        try put("keep.txt", in: support.appendingPathComponent("board.corrupt.json"))
        try FileManager.default.createSymbolicLink(at: support.appendingPathComponent("board.json"),
                                                   withDestinationURL: elsewhere.appendingPathComponent("board.json"))
        let (defaults, suite) = try boardDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let report = RetiredFeatureCleanup.removeBoard(in: support, defaults: defaults, log: { _ in })
        #expect(report.completed && report.removedFiles == ["board.corrupt-2.json"])
        #expect(try names(in: support) == ["board.json", "board.corrupt.json"])
        #expect(try names(in: support.appendingPathComponent("board.corrupt.json")) == ["keep.txt"])
        #expect(try Data(contentsOf: elsewhere.appendingPathComponent("board.json")) == Data("board.json".utf8))

        // A support folder that is itself a link leads elsewhere, however its address is written.
        let link = root.appendingPathComponent("linked")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: elsewhere)
        for address in [link, root.appendingPathComponent("linked", isDirectory: true)] {
            let (other, otherSuite) = try boardDefaults()
            defer { other.removePersistentDomain(forName: otherSuite) }
            other.set("old", forKey: "board.noteSort")
            let refused = RetiredFeatureCleanup.removeBoard(in: address, defaults: other, log: { _ in })
            #expect(refused.didRun && !refused.completed && refused.removedFiles.isEmpty)
            #expect(!other.bool(forKey: RetiredFeatureCleanup.boardCompletionKey))
            #expect(other.object(forKey: "board.noteSort") == nil)
        }
        #expect(try names(in: elsewhere) == ["board.json"])
    }

    @Test("a delete that fails is tried again on the next launch, and an absent Board is a success")
    func boardPurgeRetries() throws {
        let support = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: support) }
        try put("board.json", in: support)
        let (defaults, suite) = try boardDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let manager = FileManager.default
        // A folder without the right to write refuses the delete.
        try manager.setAttributes([.posixPermissions: 0o500], ofItemAtPath: support.path)
        let failed = RetiredFeatureCleanup.removeBoard(in: support, defaults: defaults, log: { _ in })
        try manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: support.path)
        #expect(!failed.completed && failed.failures.count == 1)
        #expect(!defaults.bool(forKey: RetiredFeatureCleanup.boardCompletionKey))
        let again = RetiredFeatureCleanup.removeBoard(in: support, defaults: defaults, log: { _ in })
        #expect(again.completed && again.removedFiles == ["board.json"])
        #expect(try names(in: support).isEmpty)

        let (fresh, freshSuite) = try boardDefaults()
        defer { fresh.removePersistentDomain(forName: freshSuite) }
        let absent = RetiredFeatureCleanup.removeBoard(in: support.appendingPathComponent("not-made-yet"), defaults: fresh, log: { _ in })
        #expect(absent.completed && absent.removedFiles.isEmpty && absent.failures.isEmpty)
        #expect(!manager.fileExists(atPath: support.appendingPathComponent("not-made-yet").path))
    }

    // MARK: - Widgets

    private func widgetsDefaults() throws -> (UserDefaults, String) {
        let suite = "retired-widgets-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: suite)), suite)
    }

    @Test("the first launch deletes exactly the Widgets settings and nothing beside them")
    func widgetsAreDeleted() throws {
        let support = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: support) }
        let (defaults, suite) = try widgetsDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        // An installation that finished the earlier passes still gets this one.
        defaults.set(true, forKey: RetiredFeatureCleanup.completionKey)
        defaults.set(true, forKey: RetiredFeatureCleanup.modelCompletionKey)
        defaults.set(true, forKey: RetiredFeatureCleanup.boardCompletionKey)
        let keys = ["myWidgets", "myWidgets.unreadable", "weatherCity", "weatherLookupAllowed"]
        defaults.set(Data("{\"boards\":{}}".utf8), forKey: "myWidgets")
        defaults.set(Data("unreadable".utf8), forKey: "myWidgets.unreadable")
        defaults.set("Fixture City", forKey: "weatherCity")
        defaults.set(true, forKey: "weatherLookupAllowed")
        let order = "meetings,templates,people,dictionary"
        defaults.set(order, forKey: "dashboard.sidebar.order.v1")
        defaults.set("keep", forKey: "myWidgets.backup")
        try put("keep.txt", in: support)

        var log: [String] = []
        let report = RetiredFeatureCleanup.removeWidgets(in: support, defaults: defaults, log: { log.append($0) })
        #expect(report.didRun && report.completed && report.failures.isEmpty)
        #expect(report.removedFolders.isEmpty && report.removedFiles.isEmpty && report.removedTables.isEmpty)
        for key in keys { #expect(defaults.object(forKey: key) == nil, "\(key) stayed") }
        #expect(defaults.string(forKey: "dashboard.sidebar.order.v1") == order)
        #expect(defaults.string(forKey: "myWidgets.backup") == "keep")
        #expect(defaults.bool(forKey: "retiredWidgetsCleanup.v1"))
        #expect(try names(in: support) == ["keep.txt"])
        #expect(log.allSatisfy { !$0.contains("Fixture City") && !$0.contains("boards") })

        // A later write belongs to the person, because the completed purge never runs again.
        for key in keys { defaults.set("later", forKey: key) }
        let logCount = log.count
        let second = RetiredFeatureCleanup.removeWidgets(in: support, defaults: defaults, log: { log.append($0) })
        #expect(!second.didRun && second.completed && second.failures.isEmpty)
        #expect(second.removedFolders.isEmpty && second.removedFiles.isEmpty && second.removedTables.isEmpty)
        for key in keys { #expect(defaults.string(forKey: key) == "later") }
        #expect(defaults.string(forKey: "dashboard.sidebar.order.v1") == order)
        #expect(log.count == logCount)
    }

    @Test("a Mac with no Widgets settings records the purge and changes nothing else")
    func emptyWidgetsPurgeSucceeds() throws {
        let support = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: support) }
        let (defaults, suite) = try widgetsDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let report = RetiredFeatureCleanup.removeWidgets(in: support, defaults: defaults, log: { _ in })

        #expect(report.didRun && report.completed && report.failures.isEmpty)
        #expect(report.removedFolders.isEmpty && report.removedFiles.isEmpty && report.removedTables.isEmpty)
        let stored = try #require(defaults.persistentDomain(forName: suite))
        #expect(Set(stored.keys) == ["retiredWidgetsCleanup.v1"])
        #expect(try names(in: support).isEmpty)
    }

    @Test("a new install with no retired folder or table records success and never fails")
    func missingTargetsSucceed() throws {
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let support = root.appendingPathComponent("support")
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let databaseURL = support.appendingPathComponent("transcriber.db")
        var db: OpaquePointer?
        #expect(sqlite3_open(databaseURL.path, &db) == SQLITE_OK)
        #expect(sqlite3_exec(db, "CREATE TABLE meetings(id INTEGER PRIMARY KEY);", nil, nil, nil) == SQLITE_OK)
        sqlite3_close(db)
        let suite = "retired-cleanup-empty-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var log: [String] = []

        let report = RetiredFeatureCleanup.run(supportDirectory: support, databaseURL: support.appendingPathComponent("missing.db"),
                                               defaults: defaults, log: { log.append($0) })

        #expect(report.didRun && report.completed && report.failures.isEmpty)
        #expect(report.removedFolders.isEmpty && report.removedTables.isEmpty)
        #expect(log.isEmpty)
        #expect(defaults.bool(forKey: RetiredFeatureCleanup.completionKey))
        #expect(try tableNames(in: databaseURL) == ["meetings"])
    }
}
