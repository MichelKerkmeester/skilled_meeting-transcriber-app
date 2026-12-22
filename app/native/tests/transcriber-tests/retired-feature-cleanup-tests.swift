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
